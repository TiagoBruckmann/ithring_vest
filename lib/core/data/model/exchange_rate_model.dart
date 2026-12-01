import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

class ExchangeRateModel extends ExchangeRateEntity {
  const ExchangeRateModel({
    required super.fromAcronym,
    required super.toAcronym,
    required super.rateScaled,
    required super.quotedAt,
  });

  /// Quotation item of the AwesomeAPI (`/json/last` and `/json/daily`). The numbers come as
  /// text. The pair is the one that was asked ([from] -> [to]): the extra items of
  /// `/json/daily` do not carry the currency codes.
  factory ExchangeRateModel.fromAwesomeJson( Map<String, dynamic> json, { required String from, required String to } ) {
    final seconds = int.parse(json["timestamp"] as String);
    return ExchangeRateModel(
      fromAcronym: from,
      toAcronym: to,
      rateScaled: _positiveRate(QuoteConverter.parseScaled(json["bid"] as String)),
      quotedAt: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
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
