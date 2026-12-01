import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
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
  });

  /// The date is stored in UTC and kept in UTC here; the UI converts it to local time.
  factory ReleaseModel.fromJson( Map<String, dynamic> json ) {
    final hasDestinationCoin = ( json["destination_coin_acronym"] as String? ?? "" ).trim().isNotEmpty;
    final hasCategoryCoin = ( json["category_coin_acronym"] as String? ?? "" ).trim().isNotEmpty;

    return ReleaseModel(
      id: json["id"] as String,
      type: ReleaseTypeEnum.fromName(json["type"] as String),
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
      "type": type.name,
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
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }
}
