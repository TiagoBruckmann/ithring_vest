import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/plugin_channel_mocks.dart';

void main() {
  const baseUrl = "https://awesome.test";
  const apiKey = "test-key";

  late List<http.Request> requests;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    setupPluginChannelMocks();
    requests = [];
  } );

  /// Data source whose client answers every request with [status] and [body].
  QuoteDataSourceImpl dataSourceWith( Object body, { int status = 200, String key = apiKey } ) {
    final client = MockClient(( request ) async {
      requests.add(request);
      return http.Response(( body is String ) ? body : jsonEncode(body), status, headers: {"content-type": "application/json; charset=utf-8"});
    });

    return QuoteDataSourceImpl.withConfig(client, baseUrl: baseUrl, apiKey: key);
  }

  /// Data source whose client fails with [error] before any response.
  QuoteDataSourceImpl failingDataSource( Exception error ) {
    final client = MockClient(( request ) async {
      requests.add(request);
      throw error;
    });

    return QuoteDataSourceImpl.withConfig(client, baseUrl: baseUrl, apiKey: apiKey);
  }

  Map<String, dynamic> quoteItem({ String bid = "5.3890", String timestamp = "1763566200" }) => {
    "code": "USD",
    "codein": "BRL",
    "name": "Dólar Americano/Real Brasileiro",
    "bid": bid,
    "ask": "5.3900",
    "timestamp": timestamp,
    "create_date": "2026-11-19 12:30:00",
  };

  Map<String, dynamic> lastBody() => {
    "USDBRL": quoteItem(),
    "BTCBRL": {...quoteItem(bid: "512345.67"), "code": "BTC"},
  };

  group( 'QuoteDataSourceImpl request', () {
    test( 'should send the api key in the x-api-key header and accept json', () async {
      // Act
      await dataSourceWith(lastBody()).getLastRates(["USD-BRL"]);

      // Assert
      final request = requests.single;
      expect(request.method, "GET");
      expect(request.headers["x-api-key"], apiKey);
      expect(request.headers["Accept"], "application/json");
      expect(request.headers.containsKey("Authorization"), isFalse);
    } );

    test( 'should call the API without the key header when there is no key', () async {
      // Act
      await dataSourceWith(lastBody(), key: "  ").getLastRates(["USD-BRL"]);

      // Assert
      expect(requests.single.headers.containsKey("x-api-key"), isFalse);
    } );

    test( 'should be built with the configuration of the environment', () {
      // Act / Assert
      expect(QuoteDataSourceImpl(MockClient(( _ ) async => http.Response("{}", 200))), isA<QuoteDataSource>());
    } );

    test( 'should wait at most 10 seconds for an answer', () {
      // Assert
      expect(QuoteDataSourceImpl.timeout, const Duration(seconds: 10));
    } );
  } );

  group( 'QuoteDataSourceImpl.getAvailablePairs', () {
    test( 'should return the pairs of the API, ignoring keys that are not ISO pairs', () async {
      // Arrange
      final dataSource = dataSourceWith({
        "USD-BRL": "Dólar Americano/Real Brasileiro",
        "BTC-BRL": "Bitcoin/Real Brasileiro",
        "usd-brl": "lower case",
        "USD-BRL,EUR-BRL": "two pairs",
      });

      // Act
      final pairs = await dataSource.getAvailablePairs();

      // Assert
      expect(requests.single.url.toString(), "$baseUrl/json/available");
      expect(pairs, {"USD-BRL", "BTC-BRL"});
    } );

    test( 'should throw InvalidResponseExceptions when the body is a json list', () async {
      // Act / Assert
      await expectLater(dataSourceWith("[]").getAvailablePairs(), throwsA(isA<InvalidResponseExceptions>()));
    } );
  } );

  group( 'QuoteDataSourceImpl.getLastRates', () {
    test( 'should ask every pair in one request', () async {
      // Act
      await dataSourceWith(lastBody()).getLastRates(["USD-BRL", "BTC-BRL"]);

      // Assert
      expect(requests.single.url.toString(), "$baseUrl/json/last/USD-BRL,BTC-BRL");
    } );

    test( 'should return the rate of each asked pair, with the pair that was asked', () async {
      // Act
      final rates = await dataSourceWith(lastBody()).getLastRates(["USD-BRL", "BTC-BRL"]);

      // Assert
      expect(rates.map((rate) => rate.pair), ["USD-BRL", "BTC-BRL"]);
      expect(rates.first.rateScaled, BigInt.from(538900000));
      expect(rates.first.quotedAt, DateTime.fromMillisecondsSinceEpoch(1763566200000, isUtc: true));
      expect(rates.last.rateScaled, BigInt.parse("51234567000000"));
    } );

    test( 'should leave out a pair missing from the answer', () async {
      // Act
      final rates = await dataSourceWith({"USDBRL": quoteItem()}).getLastRates(["USD-BRL", "EUR-BRL"]);

      // Assert
      expect(rates.map((rate) => rate.pair), ["USD-BRL"]);
    } );

    test( 'should never put an invalid pair in the request path', () async {
      // Act
      await dataSourceWith(lastBody()).getLastRates(["USD-BRL", "../json/x", "usd-brl"]);

      // Assert
      expect(requests.single.url.toString(), "$baseUrl/json/last/USD-BRL");
    } );

    test( 'should not call the API when no pair is valid', () async {
      // Act
      final rates = await dataSourceWith(lastBody()).getLastRates(["", "USD/BRL"]);

      // Assert
      expect(rates, isEmpty);
      expect(requests, isEmpty);
    } );

    test( 'should throw InvalidResponseExceptions when a rate is zero (never a zero quotation)', () async {
      // Act / Assert
      await expectLater(
        dataSourceWith({"USDBRL": quoteItem(bid: "0")}).getLastRates(["USD-BRL"]),
        throwsA(isA<InvalidResponseExceptions>()),
      );
    } );

    test( 'should throw InvalidResponseExceptions when an item is not in the expected shape', () async {
      // Act / Assert
      await expectLater(dataSourceWith({"USDBRL": "5.38"}).getLastRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );
  } );

  group( 'QuoteDataSourceImpl.getClosingRate', () {
    test( 'should ask the last rate of the pair in the period', () async {
      // Act
      await dataSourceWith([quoteItem()]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031");

      // Assert
      expect(requests.single.url.toString(), "$baseUrl/json/daily/USD-BRL/1?start_date=20261001&end_date=20261031");
    } );

    test( 'should return the first item with the asked pair (the extra items have no codes)', () async {
      // Arrange
      final item = quoteItem(bid: "5.4397", timestamp: "1793397608")
        ..remove("code")
        ..remove("codein");

      // Act
      final rate = await dataSourceWith([item]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031");

      // Assert
      expect(rate?.pair, "USD-BRL");
      expect(rate?.rateScaled, BigInt.from(543970000));
      expect(rate?.quotedAt, DateTime.fromMillisecondsSinceEpoch(1793397608000, isUtc: true));
    } );

    test( 'should return null when the period has no rate', () async {
      // Act / Assert
      expect(await dataSourceWith(<Object>[]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031"), isNull);
    } );

    test( 'should return null without calling the API for an invalid pair', () async {
      // Act
      final rate = await dataSourceWith(<Object>[]).getClosingRate("USD/BRL", startDate: "20261001", endDate: "20261031");

      // Assert
      expect(rate, isNull);
      expect(requests, isEmpty);
    } );

    test( 'should throw InvalidResponseExceptions when the body is a json object', () async {
      // Act / Assert
      await expectLater(
        dataSourceWith({"USDBRL": quoteItem()}).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031"),
        throwsA(isA<InvalidResponseExceptions>()),
      );
    } );

    test( 'should throw InvalidResponseExceptions when an item is not in the expected shape', () async {
      // Act / Assert
      await expectLater(
        dataSourceWith([quoteItem()..["bid"] = 5.4]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031"),
        throwsA(isA<InvalidResponseExceptions>()),
      );
    } );
  } );

  group( 'QuoteDataSourceImpl errors', () {
    for ( final status in [401, 403] ) {
      test( 'should throw UnauthorizedException when the API answers $status', () async {
        // Act / Assert
        await expectLater(dataSourceWith({"status": status}, status: status).getLastRates(["USD-BRL"]), throwsA(isA<UnauthorizedException>()));
      } );
    }

    for ( final status in [400, 404, 429, 500, 503] ) {
      test( 'should throw ServerExceptions when the API answers $status', () async {
        // Act / Assert
        await expectLater(dataSourceWith({"status": status}, status: status).getAvailablePairs(), throwsA(isA<ServerExceptions>()));
      } );
    }

    test( 'should throw ServerExceptions on timeout', () async {
      // Act / Assert
      await expectLater(failingDataSource(TimeoutException("slow")).getLastRates(["USD-BRL"]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw ServerExceptions when the connection fails', () async {
      // Act / Assert
      await expectLater(failingDataSource(http.ClientException("offline")).getLastRates(["USD-BRL"]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the body is not json', () async {
      // Act / Assert
      await expectLater(dataSourceWith("<html>maintenance</html>").getLastRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the body is a json list', () async {
      // Act / Assert
      await expectLater(dataSourceWith("[]").getLastRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should keep the quote unavailable key as message', () async {
      // Act
      final error = await dataSourceWith({}, status: 500).getLastRates(["USD-BRL"]).then<Object?>((_) => null, onError: ( Object e ) => e);

      // Assert
      expect(( error as ServerExceptions? )?.message, "toast.error.quote_unavailable");
    } );
  } );

  group( 'QuoteDataSourceImpl logs', () {
    late List<String> printed;
    late DebugPrintCallback originalDebugPrint;

    setUp( () {
      printed = [];
      originalDebugPrint = debugPrint;
      debugPrint = ( String? message, { int? wrapWidth } ) => printed.add(message ?? "");
    } );

    tearDown( () {
      debugPrint = originalDebugPrint;
    } );

    /// Runs [call] ignoring its error, then returns the printed log.
    Future<String> logOf( Future<Object?> Function() call ) async {
      await call().then<Object?>((value) => value, onError: ( Object _ ) => null);
      return printed.join("\n");
    }

    test( 'should log how many rates came back', () async {
      // Act
      final log = await logOf(() => dataSourceWith(lastBody()).getLastRates(["USD-BRL", "BTC-BRL", "EUR-BRL"]));

      // Assert
      expect(log, contains("Quotes getLastRates: 2 of 3 pair(s)"));
    } );

    test( 'should log the invalid pairs that were ignored', () async {
      // Act
      final log = await logOf(() => dataSourceWith(lastBody()).getLastRates(["USD-BRL", "x"]));

      // Assert
      expect(log, contains("Quotes ignored 1 invalid pair(s)"));
    } );

    test( 'should log whether the closing rate was found', () async {
      // Act
      final found = await logOf(() => dataSourceWith([quoteItem()]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031"));
      printed.clear();
      final missing = await logOf(() => dataSourceWith(<Object>[]).getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031"));

      // Assert
      expect(found, contains("Quotes getClosingRate: USD-BRL found"));
      expect(missing, contains("Quotes getClosingRate: USD-BRL without rate"));
    } );

    test( 'should log the error code of the API', () async {
      // Arrange
      final body = {"status": 404, "code": "CoinNotExists", "message": "moeda nao encontrada XYZ-BRL"};

      // Act
      final log = await logOf(() => dataSourceWith(body, status: 404).getLastRates(["XYZ-BRL"]));

      // Assert
      expect(log, contains("Quotes /json/last/XYZ-BRL failed (404): CoinNotExists"));
    } );

    test( 'should log an unauthorized answer with its code', () async {
      // Act
      final log = await logOf(() => dataSourceWith({"code": "InvalidToken"}, status: 401).getAvailablePairs());

      // Assert
      expect(log, contains("Quotes /json/available unauthorized (401): InvalidToken"));
    } );

    for ( final body in <Object>["<html>down</html>", "[]", {"status": 500}] ) {
      test( 'should log only the status when the error body has no code ($body)', () async {
        // Act
        final log = await logOf(() => dataSourceWith(body, status: 500).getAvailablePairs());

        // Assert
        expect(log, contains("Quotes /json/available failed (500)\x1B"));
      } );
    }

    test( 'should log a timeout', () async {
      // Act
      final log = await logOf(() => failingDataSource(TimeoutException("slow")).getAvailablePairs());

      // Assert
      expect(log, contains("Quotes /json/available timed out after 10s"));
    } );

    test( 'should log a connection failure', () async {
      // Act
      final log = await logOf(() => failingDataSource(http.ClientException("offline")).getAvailablePairs());

      // Assert
      expect(log, contains("Quotes /json/available connection failed"));
    } );

    test( 'should log an invalid json', () async {
      // Act
      final log = await logOf(() => dataSourceWith("<html>maintenance</html>").getAvailablePairs());

      // Assert
      expect(log, contains("Quotes /json/available answered an invalid json"));
    } );

    test( 'should log a response in an unexpected shape', () async {
      // Act
      final log = await logOf(() => dataSourceWith({"USDBRL": "none"}).getLastRates(["USD-BRL"]));

      // Assert
      expect(log, contains("Quotes getLastRates answered an unexpected shape"));
    } );
  } );
}
