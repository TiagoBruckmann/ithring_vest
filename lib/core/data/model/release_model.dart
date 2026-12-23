import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/session.dart';

class ReleaseModel extends ReleaseEntity {
  const ReleaseModel({
    required super.id,
    required super.type,
    required super.description,
    required super.amount,
    required super.date,
    required super.coin,
    super.accountId,
    super.cardId,
    super.categoryId,
    super.paymentMethodId,
    super.destinationAccountId,
    super.destinationAmount,
    super.destinationCoin,
    super.categoryAmount,
    super.categoryCoin,
    super.operation,
    super.assetAccountId,
    super.assetAmount,
    super.assetCoin,
    super.quantity,
    super.brokerageNoteId,
    super.isDayTrade,
    super.invoiceId,
  });

  /// The date is stored in UTC and kept in UTC here; the UI converts it to local time.
  /// The investment fields exist only in investment releases, where they are required.
  factory ReleaseModel.fromJson( Map<String, dynamic> json ) {
    final hasDestinationCoin = ( json["destination_coin_acronym"] as String? ?? "" ).trim().isNotEmpty;
    final hasCategoryCoin = ( json["category_coin_acronym"] as String? ?? "" ).trim().isNotEmpty;
    final type = ReleaseTypeEnum.fromName(json["type"] as String);
    final isInvestment = type.isInvestment;

    return ReleaseModel(
      id: json["id"] as String,
      type: type,
      description: json["description"] as String,
      amount: json["amount"] as int,
      date: DateTime.parse(json["date"] as String),
      accountId: json["account_id"] as String,
      cardId: json["card_id"] as String,
      categoryId: json["category_id"] as String,
      paymentMethodId: json["payment_method_id"] as String,
      destinationAccountId: json["destination_account_id"] as String,
      destinationAmount: json["destination_amount"] as int,
      coin: _coinFromJson(json, ""),
      destinationCoin: hasDestinationCoin ? _coinFromJson(json, "destination_") : null,
      categoryAmount: json["category_amount"] as int,
      categoryCoin: hasCategoryCoin ? _coinFromJson(json, "category_") : null,
      operation: isInvestment ? InvestmentOperationEnum.fromName(json["operation"] as String) : InvestmentOperationEnum.buy,
      assetAccountId: isInvestment ? json["asset_account_id"] as String : "",
      assetAmount: isInvestment ? json["asset_amount"] as int : 0,
      assetCoin: isInvestment ? _coinFromJson(json, "asset_") : null,
      quantity: isInvestment ? ( json["quantity"] as num ).toDouble() : 0,
      // Only the investments imported from a brokerage note have these fields.
      brokerageNoteId: json["brokerage_note_id"] as String? ?? "",
      isDayTrade: json["is_day_trade"] as bool? ?? false,
      // Only the expenses paid with credit and the card payments have an invoice.
      invoiceId: json["invoice_id"] as String? ?? "",
    );
  }

  factory ReleaseModel.fromEntity( ReleaseEntity entity ) {
    String id = entity.id;
    if ( id.trim().isEmpty ) {
      id = Session.utils.getRandomString(20);
    }

    return ReleaseModel(
      id: id,
      type: entity.type,
      description: entity.description,
      amount: entity.amount,
      date: entity.date,
      accountId: entity.accountId,
      cardId: entity.cardId,
      categoryId: entity.categoryId,
      paymentMethodId: entity.paymentMethodId,
      destinationAccountId: entity.destinationAccountId,
      destinationAmount: entity.destinationAmount,
      coin: entity.coin,
      destinationCoin: entity.destinationCoin,
      categoryAmount: entity.categoryAmount,
      categoryCoin: entity.categoryCoin,
      operation: entity.operation,
      assetAccountId: entity.assetAccountId,
      assetAmount: entity.assetAmount,
      assetCoin: entity.assetCoin,
      quantity: entity.quantity,
      brokerageNoteId: entity.brokerageNoteId,
      isDayTrade: entity.isDayTrade,
      invoiceId: entity.invoiceId,
    );
  }

  static CoinEntity _coinFromJson( Map<String, dynamic> json, String prefix ) {
    final acronym = json["${prefix}coin_acronym"] as String;
    return CoinEntity(
      name: "coins.$acronym",
      acronym: acronym,
      symbol: json["${prefix}coin_symbol"] as String,
      thousandSeparator: json["${prefix}thousand_separator"] as String,
      decimalSeparator: json["${prefix}decimal_separator"] as String,
      decimalPlaces: json["${prefix}decimal_places"] as int,
    );
  }

  static Map<String, dynamic> _coinToJson( CoinEntity? coin, String prefix ) {
    return {
      "${prefix}coin_acronym": coin?.acronym ?? "",
      "${prefix}coin_symbol": coin?.symbol ?? "",
      "${prefix}thousand_separator": coin?.thousandSeparator ?? "",
      "${prefix}decimal_separator": coin?.decimalSeparator ?? "",
      "${prefix}decimal_places": coin?.decimalPlaces ?? 0,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "type": type.key,
      "description": description,
      "amount": amount,
      "date": date.toUtc().toIso8601String(),
      "account_id": accountId,
      "card_id": cardId,
      "category_id": categoryId,
      "payment_method_id": paymentMethodId,
      "destination_account_id": destinationAccountId,
      "destination_amount": destinationAmount,
      ..._coinToJson(coin, ""),
      ..._coinToJson(destinationCoin, "destination_"),
      "category_amount": categoryAmount,
      ..._coinToJson(categoryCoin, "category_"),
      if ( invoiceId.isNotEmpty ) "invoice_id": invoiceId,
      if ( type.isInvestment ) ...{
        "operation": operation.name,
        "asset_account_id": assetAccountId,
        "asset_amount": assetAmount,
        ..._coinToJson(assetCoin, "asset_"),
        "quantity": quantity,
        if ( brokerageNoteId.isNotEmpty ) ...{
          "brokerage_note_id": brokerageNoteId,
          "is_day_trade": isDayTrade,
        },
      },
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }
}
