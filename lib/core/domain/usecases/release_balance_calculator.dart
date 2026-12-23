import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

/// Pure balance rules of the releases, shared by the write (data source) and the preview (page).
/// Every value is in minor units (value x 100).
abstract final class ReleaseBalanceCalculator {
  /// Used percentage of [limit], multiplied by 100 (5000 = 50%), the scale of
  /// `CoinFormatter.intToPercentage`. A limit of zero (or less) is 0%.
  static int usedPercentage( int spent, int limit ) {
    if ( limit <= 0 ) {
      return 0;
    }

    return ( spent * 10000 ) ~/ limit;
  }

  /// Balance shown in "balance after the release": the available limit of the card for an expense
  /// paid with credit, otherwise the balance of the account. It may be negative (allowed, with a
  /// visual warning). Without the account or card, there is nothing to show (null). An investment
  /// purchase leaves the account and a sale enters it ([operation]). When a release is being edited,
  /// [restoredAmount] is what undoing it gives back to that account or limit.
  static int? balanceAfter({
    required ReleaseTypeEnum type,
    required int amount,
    AccountEntity? account,
    CardEntity? card,
    InvestmentOperationEnum operation = InvestmentOperationEnum.buy,
    int restoredAmount = 0,
  }) {
    if ( type.isExpense && card != null ) {
      return card.valueLimitInCents - card.valueSpentInCents + restoredAmount - amount;
    }

    if ( account == null ) {
      return null;
    }

    final balance = account.amountInCents + restoredAmount;
    return switch ( type ) {
      ReleaseTypeEnum.revenue => balance + amount,
      ReleaseTypeEnum.expense || ReleaseTypeEnum.transfer || ReleaseTypeEnum.cardPayment => balance - amount,
      ReleaseTypeEnum.investment => operation.isBuy ? balance - amount : balance + amount,
    };
  }
}
