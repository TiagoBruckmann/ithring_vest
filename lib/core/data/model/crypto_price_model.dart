import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

class CryptoPriceModel extends CryptoPriceEntity {
  const CryptoPriceModel({
    required super.ticker,
    required super.coinAcronym,
    required super.priceScaled,
    required super.quotedAt,
  });

  /// Item of `coins[]` from `GET /v2/crypto`.
  factory CryptoPriceModel.fromBrapiJson( Map<String, dynamic> json ) {
    final price = QuoteConverter.scaledFromNum(json["regularMarketPrice"] as num);
    if ( price == null || price <= BigInt.zero ) {
      throw const FormatException("invalid price");
    }

    return CryptoPriceModel(
      ticker: json["coin"] as String,
      coinAcronym: json["currency"] as String,
      priceScaled: price,
      quotedAt: DateTime.parse(json["regularMarketTime"] as String).toUtc(),
    );
  }
}
