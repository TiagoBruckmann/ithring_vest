import 'package:equatable/equatable.dart';

/// Price of one unit of the crypto [ticker] in [coinAcronym] (ISO code), scaled by
/// `QuoteConverter.scaleFactor`.
class CryptoPriceEntity extends Equatable {
  final String ticker, coinAcronym;
  final BigInt priceScaled;

  /// When the price was taken (UTC).
  final DateTime quotedAt;

  const CryptoPriceEntity({
    required this.ticker,
    required this.coinAcronym,
    required this.priceScaled,
    required this.quotedAt,
  });

  static String keyOf( String ticker, String coinAcronym ) => "${ticker.trim()}-${coinAcronym.trim()}";

  String get key => keyOf(ticker, coinAcronym);

  @override
  String toString() => "CryptoPriceEntity($key)";

  @override
  List<Object?> get props => [ticker, coinAcronym, priceScaled, quotedAt];
}
