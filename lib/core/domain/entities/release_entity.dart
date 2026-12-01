import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

/// An expense, revenue or transfer. Stored in `releases/{yyyy-MM}/{uid}/{id}`, where the month is
/// the local month of [date] (the same budget month rule of the categories).
///
/// Money is always in minor units (value x 100): [amount] in the currency of the origin ([coin]),
/// [destinationAmount] in the currency of the destination account of a transfer ([destinationCoin])
/// and [categoryAmount] in the currency of the category ([categoryCoin]).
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

  /// Value added to the spent value of the category, in its currency: the [amount] itself in the
  /// same currency, converted (or informed by the user) in another one. Zero for a transfer.
  final int categoryAmount;

  /// Currency of the category (expense and revenue); null for a transfer.
  final CoinEntity? categoryCoin;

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
    this.categoryAmount = 0,
    this.categoryCoin,
  });

  bool get isCredit => type.isExpense && cardId.trim().isNotEmpty;

  /// Transfer to an account in another currency, compared by the ISO code (never by the symbol).
  bool get isCrossCurrencyTransfer {
    final destination = destinationCoin;
    return type.isTransfer && destination != null && destination.acronym != coin.acronym;
  }

  /// Expense or revenue in a category of another currency, compared by the ISO code.
  bool get isCrossCurrencyCategory {
    final category = categoryCoin;
    return !type.isTransfer && category != null && category.acronym != coin.acronym;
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
  int get categoryDelta => type.isTransfer ? 0 : categoryAmount;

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
    categoryAmount,
    categoryCoin,
  ];
}
