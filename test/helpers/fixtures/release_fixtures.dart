import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

import 'coin_fixtures.dart';

/// Fixed "now" of the release tests: 15/11/2026 10:30 (local).
final DateTime releaseNow = DateTime(2026, 11, 15, 10, 30);

const pixMethod = PaymentMethodEntity(id: "pix", name: "payment_method.pix");
const creditMethod = PaymentMethodEntity(id: "credit", name: PaymentMethodEntity.creditName);
const debitMethod = PaymentMethodEntity(id: "debit", name: "payment_method.debit");

/// Payment methods in the display order (PIX, credit, debit).
const List<PaymentMethodEntity> samplePaymentMethods = [pixMethod, creditMethod, debitMethod];

ReleaseEntity buildRelease({
  String id = "release",
  ReleaseTypeEnum type = ReleaseTypeEnum.expense,
  String description = "Almoço",
  int amount = 3500,
  DateTime? date,
  CoinEntity coin = brl,
  String accountId = "checking",
  String cardId = "",
  String categoryId = "house",
  String paymentMethodId = "pix",
  String destinationAccountId = "",
  int destinationAmount = 0,
  CoinEntity? destinationCoin,
  int? categoryAmount,
  CoinEntity? categoryCoin,
  String invoiceId = "",
} ) {
  return ReleaseEntity(
    id: id,
    type: type,
    description: description,
    amount: amount,
    date: date ?? releaseNow,
    coin: coin,
    accountId: accountId,
    cardId: cardId,
    categoryId: categoryId,
    paymentMethodId: paymentMethodId,
    destinationAccountId: destinationAccountId,
    destinationAmount: destinationAmount,
    destinationCoin: destinationCoin,
    // Same currency by default: the category receives the amount itself (none for a transfer).
    categoryAmount: categoryAmount ?? ( type.isTransfer ? 0 : amount ),
    categoryCoin: categoryCoin ?? ( type.isTransfer ? null : coin ),
    invoiceId: invoiceId,
  );
}

/// Investment release: [amount] leaves (buy) or enters (sell) the account in [coin]; the asset
/// receives [assetAmount] (default: the amount itself) in [assetCoin] (default: [coin]).
ReleaseEntity buildInvestment({
  String id = "investment",
  InvestmentOperationEnum operation = InvestmentOperationEnum.buy,
  String description = "Aporte",
  int amount = 50000,
  DateTime? date,
  CoinEntity coin = brl,
  String accountId = "checking",
  String assetAccountId = "stock",
  int? assetAmount,
  CoinEntity? assetCoin,
  double quantity = 5,
  String brokerageNoteId = "",
  bool isDayTrade = false,
} ) {
  return ReleaseEntity(
    id: id,
    type: ReleaseTypeEnum.investment,
    description: description,
    amount: amount,
    date: date ?? releaseNow,
    coin: coin,
    accountId: accountId,
    operation: operation,
    assetAccountId: assetAccountId,
    assetAmount: assetAmount ?? amount,
    assetCoin: assetCoin ?? coin,
    quantity: quantity,
    brokerageNoteId: brokerageNoteId,
    isDayTrade: isDayTrade,
  );
}
