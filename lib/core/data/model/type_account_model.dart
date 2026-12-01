import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/data/model/icon_model.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';

class TypeAccountModel extends TypeAccountEntity with Equatable {
  TypeAccountModel({ required super.id, required super.name, required super.decimalPlaces, super.icon, super.rate, super.isInvestmentAccount, super.hasRate, super.hasQtdStock, super.cryptoTicker });

  factory TypeAccountModel.fromJson( Map<String, dynamic> json ) {
    return TypeAccountModel(
      id: json["id"] as String,
      name: json["name"] as String,
      icon: IconModel.tryFromJson(json),
      rate: ( json["rate"] as num? )?.toInt(),
      isInvestmentAccount: json["is_investment_account"] as bool? ?? false,
      hasRate: json["has_rate"] as bool? ?? false,
      hasQtdStock: json["has_qtd_stock"] as bool? ?? false,
      decimalPlaces: json["decimal_places"] as int,
      // Only the crypto types have a ticker.
      cryptoTicker: json["crypto_ticker"] as String?,
    );
  }

}
