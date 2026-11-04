import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';

class CoinModel extends CoinEntity with Equatable {
  CoinModel({ required super.name, required super.acronym, required super.symbol, required super.thousandSeparator, required super.decimalSeparator, required super.decimalPlaces });

  factory CoinModel.fromJson( Map<String, dynamic> json ) {
    return CoinModel(
      acronym: json["acronym"] as String,
      name: json["name"] as String,
      symbol: json["symbol"] as String,
      thousandSeparator: json["thousand_separator"] as String,
      decimalSeparator: json["decimal_separator"] as String,
      decimalPlaces: json["decimal_places"] as int,
    );
  }

}
