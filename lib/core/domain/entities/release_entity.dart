import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

/// An expense, revenue or transfer. Stored in `releases/{yyyy-MM}/{uid}/{id}`, where the month is
/// the local month of [date] (the same budget month rule of the categories).
///
/// Money is always in minor units (value x 100): [amount] in the currency of the origin ([coin]),
/// [destinationAmount] in the currency of the destination account of a transfer ([destinationCoin]).
class ReleaseEntity extends Equatable {
  final String id, description;
  final ReleaseTypeEnum type;
  final int amount;

  /// Local date chosen by the user; persisted in UTC.
  final DateTime date;

  /// Account charged (expense not paid with credit) or credited (revenue); origin of a transfer.
  final String accountId;

  /// Credit card charged by an expense paid with credit.
  final String cardId;

  /// Monthly category (expense and revenue).
  final String categoryId;

  /// Payment method of an expense.
  final String paymentMethodId;

  final String destinationAccountId;
  final int destinationAmount;
  final CoinEntity coin;
  final CoinEntity? destinationCoin;

  const ReleaseEntity({
    required this.type,
    required this.description,
    required this.amount,
    required this.date,
    required this.coin,
    this.id = "",
    this.accountId = "",
    this.cardId = "",
    this.categoryId = "",
    this.paymentMethodId = "",
    this.destinationAccountId = "",
    this.destinationAmount = 0,
    this.destinationCoin,
  });

  bool get isCredit => type.isExpense && cardId.trim().isNotEmpty;

  /// Transfer to an account in another currency, compared by the ISO code (never by the symbol).
  bool get isCrossCurrencyTransfer {
    final destination = destinationCoin;
    return type.isTransfer && destination != null && destination.acronym != coin.acronym;
  }

  /// Budget month of the release (local month of [date]), e.g. "2026-11".
  String get monthKey => monthKeyOf(date);

  static String monthKeyOf( DateTime date ) {
    final local = date.toLocal();
    return "${local.year}-${local.month.toString().padLeft(2, "0")}";
  }

  /// Change applied to the balance of each account, in minor units.
  Map<String, int> get accountDeltas {
    return switch ( type ) {
      ReleaseTypeEnum.expense => isCredit ? const {} : { accountId: -amount },
      ReleaseTypeEnum.revenue => { accountId: amount },
      ReleaseTypeEnum.transfer => { accountId: -amount, destinationAccountId: destinationAmount },
    };
  }

  /// Change applied to the spent value of the credit card.
  int get cardDelta => isCredit ? amount : 0;

  /// Change applied to the spent value of the monthly category (none for a transfer).
  int get categoryDelta => type.isTransfer ? 0 : amount;

  @override
  String toString() => "ReleaseEntity($id, ${type.name})";

  @override
  List<Object?> get props => [
    id,
    type,
    description,
    amount,
    date,
    accountId,
    cardId,
    categoryId,
    paymentMethodId,
    destinationAccountId,
    destinationAmount,
    coin,
    destinationCoin,
  ];
}
