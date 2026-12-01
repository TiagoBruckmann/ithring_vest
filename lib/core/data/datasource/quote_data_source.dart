import 'dart:async';
import 'dart:convert';

import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';
import 'package:ithring_vest/core/domain/source/local/env_settings.dart';
import 'package:ithring_vest/session.dart';

/// Quotations from the AwesomeAPI (https://docs.awesomeapi.com.br/api-de-moedas), always by
/// ISO code, in pairs like "USD-BRL" (crypto too: "BTC-BRL").
abstract class QuoteDataSource {
  /// Every pair the API quotes. An unknown pair fails the whole `/json/last` request, so only
  /// pairs from this set are asked.
  Future<Set<String>> getAvailablePairs();

  /// Current rate of each of [pairs] (one request). Pairs missing from the answer are left out.
  Future<List<ExchangeRateModel>> getLastRates( List<String> pairs );

  /// Last rate of [pair] between [startDate] and [endDate] (`yyyyMMdd`), or null when the
  /// period has none.
  Future<ExchangeRateModel?> getClosingRate( String pair, { required String startDate, required String endDate } );
}

@Injectable(as: QuoteDataSource)
class QuoteDataSourceImpl implements QuoteDataSource {
  final http.Client _client;
  final String _baseUrl;
  final String _apiKey;

  QuoteDataSourceImpl( this._client ) : _baseUrl = EnvSettings.quoteApiUrl, _apiKey = EnvSettings.quoteApiKey;

  @visibleForTesting
  QuoteDataSourceImpl.withConfig( this._client, { required String baseUrl, required String apiKey } ) : _baseUrl = baseUrl, _apiKey = apiKey;

  static const Duration timeout = Duration(seconds: 10);

  /// ISO codes only: anything else never reaches the request path.
  static final RegExp _pairPattern = RegExp(r'^[A-Z]{2,6}-[A-Z]{2,6}$');

  @override
  Future<Set<String>> getAvailablePairs() async {
    final json = await _get("/json/available");
    return _parse("getAvailablePairs", () => json.keys.where(_pairPattern.hasMatch).toSet());
  }

  @override
  Future<List<ExchangeRateModel>> getLastRates( List<String> pairs ) async {
    final validPairs = _validPairs(pairs);
    if ( validPairs.isEmpty ) {
      return const [];
    }

    final json = await _get("/json/last/${validPairs.join(",")}");
    final rates = _parse("getLastRates", () {
      return [
        for ( final pair in validPairs )
          if ( json[pair.replaceAll("-", "")] != null )
            _rateOf(pair, json[pair.replaceAll("-", "")] as Map<String, dynamic>),
      ];
    });

    Session.logs.successLog("Quotes getLastRates: ${rates.length} of ${validPairs.length} pair(s)");
    return rates;
  }

  @override
  Future<ExchangeRateModel?> getClosingRate( String pair, { required String startDate, required String endDate } ) async {
    if ( _validPairs([pair]).isEmpty ) {
      return null;
    }

    final json = await _get("/json/daily/$pair/1", query: { "start_date": startDate, "end_date": endDate }, isList: true);
    final rate = _parse("getClosingRate", () {
      final items = json["items"] as List<dynamic>;
      return ( items.isEmpty ) ? null : _rateOf(pair, items.first as Map<String, dynamic>);
    });

    Session.logs.successLog("Quotes getClosingRate: $pair ${( rate == null ) ? "without rate" : "found"}");
    return rate;
  }

  List<String> _validPairs( List<String> pairs ) {
    final valid = pairs.where(_pairPattern.hasMatch).toList();
    if ( valid.length != pairs.length ) {
      Session.logs.errorLog("Quotes ignored ${pairs.length - valid.length} invalid pair(s)");
    }

    return valid;
  }

  static ExchangeRateModel _rateOf( String pair, Map<String, dynamic> json ) {
    final codes = pair.split("-");
    return ExchangeRateModel.fromAwesomeJson(json, from: codes.first, to: codes.last);
  }

  /// GET [path] as a json object. A list answer ([isList]) is wrapped as `{"items": [...]}`.
  Future<Map<String, dynamic>> _get( String path, { Map<String, String>? query, bool isList = false } ) async {
    final uri = Uri.parse("$_baseUrl$path").replace(queryParameters: query);
    final metric = Session.performance.newHttpMetric("$_baseUrl$path", HttpMethod.Get);
    await metric.start();

    try {
      final response = await _client
          .get(uri, headers: {
            "Accept": "application/json",
            // Optional: without a key the API still answers (short cache, lower limit).
            if ( _apiKey.trim().isNotEmpty ) "x-api-key": _apiKey.trim(),
          })
          .timeout(timeout);

      metric.httpResponseCode = response.statusCode;
      return _decode(path, response, isList: isList);

    } on TimeoutException {
      Session.logs.errorLog("Quotes $path timed out after ${timeout.inSeconds}s");
      throw ServerExceptions("toast.error.quote_unavailable");
    } on http.ClientException {
      Session.logs.errorLog("Quotes $path connection failed");
      throw ServerExceptions("toast.error.quote_unavailable");
    } finally {
      await metric.stop();
    }
  }

  Map<String, dynamic> _decode( String path, http.Response response, { required bool isList } ) {
    final status = response.statusCode;
    if ( status == 401 || status == 403 ) {
      // Invalid key: expected, not a crash.
      Session.logs.errorLog("Quotes $path unauthorized ($status)${_errorDetails(response.body)}");
      throw UnauthorizedException("toast.error.quote_unavailable");
    }

    if ( status != 200 ) {
      Session.logs.errorLog("Quotes $path failed ($status)${_errorDetails(response.body)}");
      throw ServerExceptions("toast.error.quote_unavailable");
    }

    try {
      final json = jsonDecode(response.body);
      return isList ? { "items": json as List<dynamic> } : json as Map<String, dynamic>;
    } catch (e, st) {
      Session.logs.errorLog("Quotes $path answered an invalid json");
      Session.crash.onError("quote_decode_error", error: e.runtimeType.toString(), stackTrace: st);
      throw InvalidResponseExceptions("toast.error.quote_unavailable");
    }
  }

  /// A response in an unexpected shape is an invalid response, never a zero quotation.
  T _parse<T>( String method, T Function() parse ) {
    try {
      return parse();
    } catch (e, st) {
      Session.logs.errorLog("Quotes $method answered an unexpected shape");
      Session.crash.onError("${method}_invalid_response", error: e.runtimeType.toString(), stackTrace: st);
      throw InvalidResponseExceptions("toast.error.quote_unavailable");
    }
  }

  /// Error code of an AwesomeAPI error body (e.g. ": CoinNotExists"), or empty when it has none.
  static String _errorDetails( String body ) {
    try {
      final json = jsonDecode(body);
      if ( json is! Map<String, dynamic> ) {
        return "";
      }

      final code = json["code"];
      return ( code is String ) ? ": $code" : "";
    } on FormatException {
      return "";
    }
  }
}
