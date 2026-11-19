import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

class ExchangeRateModel extends ExchangeRateEntity {
  const ExchangeRateModel({
    required super.fromAcronym,
    required super.toAcronym,
    required super.rateScaled,
    required super.quotedAt,
  });

  /// Item of `currency[]` from `GET /v2/currency`. The Brapi returns the numbers as text.
  factory ExchangeRateModel.fromBrapiJson( Map<String, dynamic> json ) {
    final seconds = int.parse(json["updatedAtTimestamp"] as String);
    return ExchangeRateModel(
      fromAcronym: json["fromCurrency"] as String,
      toAcronym: json["toCurrency"] as String,
      rateScaled: _positiveRate(QuoteConverter.parseScaled(json["bidPrice"] as String)),
      quotedAt: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
    );
  }

  /// Item of `results[]` from `GET /v2/currency/historical`: the last observation of the period
  /// (the closing rate). Null when the period has no observation.
  static ExchangeRateModel? tryFromHistoricalJson( Map<String, dynamic> json ) {
    final observations = ( json["observations"] as List<dynamic> ).cast<Map<String, dynamic>>();
    if ( observations.isEmpty ) {
      return null;
    }

    // Dates are "yyyy-MM-dd", so the text order is the date order.
    final last = observations.reduce((a, b) => ( a["date"] as String ).compareTo(b["date"] as String) >= 0 ? a : b);
    final date = DateTime.parse(last["date"] as String);

    return ExchangeRateModel(
      fromAcronym: json["fromCurrency"] as String,
      toAcronym: json["toCurrency"] as String,
      rateScaled: _positiveRate(QuoteConverter.scaledFromNum(last["value"] as num)),
      quotedAt: DateTime.utc(date.year, date.month, date.day),
    );
  }

  /// Rate kept in the local cache of the monthly summaries.
  factory ExchangeRateModel.fromJson( Map<String, dynamic> json ) {
    return ExchangeRateModel(
      fromAcronym: json["from"] as String,
      toAcronym: json["to"] as String,
      rateScaled: BigInt.parse(json["rate_scaled"] as String),
      quotedAt: DateTime.parse(json["quoted_at"] as String).toUtc(),
    );
  }

  factory ExchangeRateModel.fromEntity( ExchangeRateEntity rate ) {
    return ExchangeRateModel(
      fromAcronym: rate.fromAcronym,
      toAcronym: rate.toAcronym,
      rateScaled: rate.rateScaled,
      quotedAt: rate.quotedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "from": fromAcronym,
      "to": toAcronym,
      "rate_scaled": rateScaled.toString(),
      "quoted_at": quotedAt.toUtc().toIso8601String(),
    };
  }

  /// A missing or zero rate is an invalid response, never a conversion to zero.
  static BigInt _positiveRate( BigInt? value ) {
    if ( value == null || value <= BigInt.zero ) {
      throw const FormatException("invalid rate");
    }

    return value;
  }
}
