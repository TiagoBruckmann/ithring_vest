import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

/// An expense, revenue, transfer or investment. Stored in `releases/{yyyy-MM}/{uid}/{id}`, where
/// the month is the local month of [date] (the same budget month rule of the categories).
///
/// Money is always in minor units (value x 100): [amount] in the currency of the account ([coin]),
/// [destinationAmount] in the currency of the destination account of a transfer ([destinationCoin]),
/// [categoryAmount] in the currency of the category ([categoryCoin]) and [assetAmount] in the
/// currency of the asset of an investment ([assetCoin]).
class ReleaseEntity extends Equatable {
  final String id, description;
  final ReleaseTypeEnum type;
  final int amount;

  /// Local date chosen by the user; persisted in UTC.
  final DateTime date;

  /// Account charged (expense not paid with credit) or credited (revenue); origin of a transfer;
  /// account that pays a purchase or receives a sale of an investment.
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
  /// same currency, converted (or informed by the user) in another one. Zero without category.
  final int categoryAmount;

  /// Currency of the category (expense and revenue); null without category.
  final CoinEntity? categoryCoin;

  /// Purchase or sale of an investment.
  final InvestmentOperationEnum operation;

  /// Investment account (asset) bought or sold.
  final String assetAccountId;

  /// Value of the investment in the currency of the asset: the [amount] itself in the same
  /// currency, converted (or informed by the user) in another one.
  final int assetAmount;

  /// Currency of the asset; null for the other releases.
  final CoinEntity? assetCoin;

  /// Quantity bought or sold (shares, units, crypto); zero for an asset without quantity.
  final double quantity;

  /// Brokerage note that created the investment (`brokerage_notes/{uid}/{uid}/{id}`); empty for a
  /// release registered by hand.
  final String brokerageNoteId;

  /// Investment marked as day trade in its brokerage note.
  final bool isDayTrade;

  /// Invoice of the card (`invoices/{uid}/{uid}/{id}`) that has an expense paid with credit, or
  /// that was paid by a card payment; empty for the other releases.
  final String invoiceId;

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
    this.operation = InvestmentOperationEnum.buy,
    this.assetAccountId = "",
    this.assetAmount = 0,
    this.assetCoin,
    this.quantity = 0,
    this.brokerageNoteId = "",
    this.isDayTrade = false,
    this.invoiceId = "",
  });

  bool get isCredit => type.isExpense && cardId.trim().isNotEmpty;

  /// The same charge: only the description and the category may differ.
  bool hasSameCharge( ReleaseEntity other ) {
    return amount == other.amount
      && coin.acronym == other.coin.acronym
      && cardId == other.cardId
      && accountId == other.accountId
      && paymentMethodId == other.paymentMethodId
      && date.isAtSameMomentAs(other.date);
  }

  /// Transfer to an account in another currency, compared by the ISO code (never by the symbol).
  bool get isCrossCurrencyTransfer {
    final destination = destinationCoin;
    return type.isTransfer && destination != null && destination.acronym != coin.acronym;
  }

  /// Expense or revenue in a category of another currency, compared by the ISO code.
  bool get isCrossCurrencyCategory {
    final category = categoryCoin;
    return type.hasCategory && category != null && category.acronym != coin.acronym;
  }

  /// Investment in an asset of another currency, compared by the ISO code.
  bool get isCrossCurrencyAsset {
    final asset = assetCoin;
    return type.isInvestment && asset != null && asset.acronym != coin.acronym;
  }

  /// Budget month of the release (local month of [date]), e.g. "2026-11".
  String get monthKey => monthKeyOf(date);

  static String monthKeyOf( DateTime date ) {
    final local = date.toLocal();
    return "${local.year}-${local.month.toString().padLeft(2, "0")}";
  }

  /// Change applied to the balance of each common account, in minor units (the asset of an
  /// investment is updated by the investment rules, not by a delta).
  Map<String, int> get accountDeltas {
    return switch ( type ) {
      ReleaseTypeEnum.expense => isCredit ? const {} : { accountId: -amount },
      ReleaseTypeEnum.revenue => { accountId: amount },
      ReleaseTypeEnum.transfer => { accountId: -amount, destinationAccountId: destinationAmount },
      ReleaseTypeEnum.investment => { accountId: operation.isBuy ? -amount : amount },
      ReleaseTypeEnum.cardPayment => { accountId: -amount },
    };
  }

  /// Change applied to the spent value of the credit card.
  int get cardDelta => isCredit ? amount : 0;

  /// Change applied to the spent value of the monthly category (none without category).
  int get categoryDelta => type.hasCategory ? categoryAmount : 0;

  /// Net value invested by the release, in the currency of the account: positive on a purchase,
  /// negative on a sale and zero for the other releases (the analysis sums it per month).
  int get investedAmount {
    if ( !type.isInvestment ) {
      return 0;
    }

    return operation.isBuy ? amount : -amount;
  }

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
    operation,
    assetAccountId,
    assetAmount,
    assetCoin,
    quantity,
    brokerageNoteId,
    isDayTrade,
    invoiceId,
  ];
}
