import 'package:equatable/equatable.dart';

/// Quotation of one currency pair: [rateScaled] units of [toAcronym] per unit of
/// [fromAcronym], scaled by `QuoteConverter.scaleFactor`. Currencies are always ISO codes.
class ExchangeRateEntity extends Equatable {
  final String fromAcronym, toAcronym;
  final BigInt rateScaled;

  /// When the quotation was taken (UTC).
  final DateTime quotedAt;

  const ExchangeRateEntity({
    required this.fromAcronym,
    required this.toAcronym,
    required this.rateScaled,
    required this.quotedAt,
  });

  /// Pair in the AwesomeAPI format, e.g. "USD-BRL".
  static String pairOf( String fromAcronym, String toAcronym ) => "${fromAcronym.trim()}-${toAcronym.trim()}";

  String get pair => pairOf(fromAcronym, toAcronym);

  @override
  String toString() => "ExchangeRateEntity($pair)";

  @override
  List<Object?> get props => [fromAcronym, toAcronym, rateScaled, quotedAt];
}
