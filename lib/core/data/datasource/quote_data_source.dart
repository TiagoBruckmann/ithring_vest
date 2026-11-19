import 'dart:async';
import 'dart:convert';

import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/crypto_price_model.dart';
import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';
import 'package:ithring_vest/core/domain/source/local/env_settings.dart';
import 'package:ithring_vest/session.dart';

/// Quotations from the Brapi (https://brapi.dev/docs), always by ISO code.
abstract class QuoteDataSource {
  /// Current rates of [pairs] in the "USD-BRL" format.
  Future<List<ExchangeRateModel>> getExchangeRates( List<String> pairs );

  /// Current price of one unit of [ticker] in [coinAcronym].
  Future<CryptoPriceModel> getCryptoPrice( String ticker, String coinAcronym );

  /// Last rate (closing) of each pair between [startDate] and [endDate] (`yyyy-MM-dd`). Pairs
  /// without observations or outside the plan are just missing from the result.
  Future<List<ExchangeRateModel>> getClosingRates( List<String> pairs, { required String startDate, required String endDate } );
}

@Injectable(as: QuoteDataSource)
class QuoteDataSourceImpl implements QuoteDataSource {
  final http.Client _client;
  final String _baseUrl;
  final String _token;

  QuoteDataSourceImpl( this._client ) : _baseUrl = EnvSettings.brapiUrl, _token = EnvSettings.brapiToken;

  @visibleForTesting
  QuoteDataSourceImpl.withConfig( this._client, { required String baseUrl, required String token } ) : _baseUrl = baseUrl, _token = token;

  static const Duration timeout = Duration(seconds: 10);

  @override
  Future<List<ExchangeRateModel>> getExchangeRates( List<String> pairs ) async {
    final json = await _get("/v2/currency", { "currency": pairs.join(",") });
    return _parse("getExchangeRates", () {
      return ( json["currency"] as List<dynamic> )
          .map((item) => ExchangeRateModel.fromBrapiJson(item as Map<String, dynamic>))
          .toList();
    });
  }

  @override
  Future<CryptoPriceModel> getCryptoPrice( String ticker, String coinAcronym ) async {
    final json = await _get("/v2/crypto", { "coin": ticker, "currency": coinAcronym });
    return _parse("getCryptoPrice", () {
      final coins = json["coins"] as List<dynamic>;
      return CryptoPriceModel.fromBrapiJson(coins.first as Map<String, dynamic>);
    });
  }

  @override
  Future<List<ExchangeRateModel>> getClosingRates( List<String> pairs, { required String startDate, required String endDate } ) async {
    final json = await _get("/v2/currency/historical", {
      "currency": pairs.join(","),
      "startDate": startDate,
      "endDate": endDate,
    });

    return _parse("getClosingRates", () {
      return ( json["results"] as List<dynamic> )
          .map((item) => ExchangeRateModel.tryFromHistoricalJson(item as Map<String, dynamic>))
          .whereType<ExchangeRateModel>()
          .toList();
    });
  }

  Future<Map<String, dynamic>> _get( String path, Map<String, String> query ) async {
    // Without a token every call would fail: do not spend the request quota.
    if ( _token.trim().isEmpty ) {
      throw UnauthorizedException("toast.error.quote_unavailable");
    }

    final uri = Uri.parse("$_baseUrl$path").replace(queryParameters: query);
    final metric = Session.performance.newHttpMetric("$_baseUrl$path", HttpMethod.Get);
    await metric.start();

    try {
      final response = await _client
          .get(uri, headers: { "Authorization": "Bearer $_token", "Accept": "application/json" })
          .timeout(timeout);

      metric.httpResponseCode = response.statusCode;
      return _decode(response);

    } on TimeoutException {
      throw ServerExceptions("toast.error.quote_unavailable");
    } on http.ClientException {
      throw ServerExceptions("toast.error.quote_unavailable");
    } finally {
      await metric.stop();
    }
  }

  Map<String, dynamic> _decode( http.Response response ) {
    final status = response.statusCode;
    if ( status == 401 || status == 403 ) {
      // Invalid token or module outside the plan: expected, not a crash.
      Session.logs.errorLog("Brapi unauthorized ($status)");
      throw UnauthorizedException("toast.error.quote_unavailable");
    }

    if ( status != 200 ) {
      Session.logs.errorLog("Brapi failed ($status)");
      throw ServerExceptions("toast.error.quote_unavailable");
    }

    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e, st) {
      Session.crash.onError("quote_decode_error", error: e.runtimeType.toString(), stackTrace: st);
      throw InvalidResponseExceptions("toast.error.quote_unavailable");
    }
  }

  /// A response in an unexpected shape is an invalid response, never a zero quotation.
  T _parse<T>( String method, T Function() parse ) {
    try {
      return parse();
    } catch (e, st) {
      Session.crash.onError("${method}_invalid_response", error: e.runtimeType.toString(), stackTrace: st);
      throw InvalidResponseExceptions("toast.error.quote_unavailable");
    }
  }
}
