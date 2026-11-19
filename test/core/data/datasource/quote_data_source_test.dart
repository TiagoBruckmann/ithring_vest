import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/plugin_channel_mocks.dart';

void main() {
  const baseUrl = "https://brapi.test/api";
  const token = "test-token";

  late List<http.Request> requests;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    setupPluginChannelMocks();
    requests = [];
  } );

  /// Data source whose client answers every request with [status] and [body].
  QuoteDataSourceImpl dataSourceWith( Object body, { int status = 200, String apiToken = token } ) {
    final client = MockClient(( request ) async {
      requests.add(request);
      return http.Response(( body is String ) ? body : jsonEncode(body), status, headers: {"content-type": "application/json; charset=utf-8"});
    });

    return QuoteDataSourceImpl.withConfig(client, baseUrl: baseUrl, token: apiToken);
  }

  /// Data source whose client fails with [error] before any response.
  QuoteDataSourceImpl failingDataSource( Exception error ) {
    final client = MockClient(( request ) async {
      requests.add(request);
      throw error;
    });

    return QuoteDataSourceImpl.withConfig(client, baseUrl: baseUrl, token: token);
  }

  Map<String, dynamic> currencyBody() => {
    "currency": [
      {
        "fromCurrency": "USD",
        "toCurrency": "BRL",
        "name": "Dólar Americano/Real Brasileiro",
        "bidPrice": "5.3890",
        "askPrice": "5.3900",
        "updatedAtTimestamp": "1763566200",
      },
      {
        "fromCurrency": "EUR",
        "toCurrency": "BRL",
        "name": "Euro/Real Brasileiro",
        "bidPrice": "6.2",
        "askPrice": "6.21",
        "updatedAtTimestamp": "1763566200",
      },
    ],
  };

  Map<String, dynamic> cryptoBody() => {
    "coins": [
      {
        "currency": "BRL",
        "coin": "BTC",
        "coinName": "Bitcoin",
        "regularMarketPrice": 512345.67,
        "regularMarketTime": "2026-11-19T15:30:00.000Z",
      },
    ],
  };

  Map<String, dynamic> historicalBody() => {
    "results": [
      {
        "fromCurrency": "USD",
        "toCurrency": "BRL",
        "observations": [
          {"date": "2026-02-26", "value": 5.6},
          {"date": "2026-02-27", "value": 5.7},
        ],
      },
      {
        "fromCurrency": "EUR",
        "toCurrency": "BRL",
        "observations": <Map<String, dynamic>>[],
      },
    ],
  };

  group( 'QuoteDataSourceImpl request', () {
    test( 'should throw UnauthorizedException without calling the client when the token is empty', () async {
      // Arrange
      final dataSource = dataSourceWith(currencyBody(), apiToken: "  ");

      // Act / Assert
      await expectLater(dataSource.getExchangeRates(["USD-BRL"]), throwsA(isA<UnauthorizedException>()));
      expect(requests, isEmpty);
    } );

    test( 'should send the token as a Bearer authorization and accept json', () async {
      // Arrange
      final dataSource = dataSourceWith(currencyBody());

      // Act
      await dataSource.getExchangeRates(["USD-BRL"]);

      // Assert
      final request = requests.single;
      expect(request.method, "GET");
      expect(request.headers["Authorization"], "Bearer $token");
      expect(request.headers["Accept"], "application/json");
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

  group( 'QuoteDataSourceImpl.getExchangeRates', () {
    test( 'should ask every pair in one request', () async {
      // Arrange
      final dataSource = dataSourceWith(currencyBody());

      // Act
      await dataSource.getExchangeRates(["USD-BRL", "EUR-BRL"]);

      // Assert
      final url = requests.single.url;
      expect(url.toString(), startsWith("$baseUrl/v2/currency?"));
      expect(url.queryParameters, {"currency": "USD-BRL,EUR-BRL"});
    } );

    test( 'should return every rate of the response', () async {
      // Arrange
      final dataSource = dataSourceWith(currencyBody());

      // Act
      final result = await dataSource.getExchangeRates(["USD-BRL", "EUR-BRL"]);

      // Assert
      expect(result.map((rate) => rate.pair), ["USD-BRL", "EUR-BRL"]);
      expect(result.first.rateScaled, BigInt.from(538900000));
      expect(result.last.rateScaled, BigInt.from(620000000));
    } );

    test( 'should throw InvalidResponseExceptions when a rate is zero (never a zero quotation)', () async {
      // Arrange
      final body = currencyBody();
      ( ( body["currency"] as List<dynamic> ).first as Map<String, dynamic> )["bidPrice"] = "0";

      // Act / Assert
      await expectLater(dataSourceWith(body).getExchangeRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the json is not in the expected shape', () async {
      // Act / Assert
      await expectLater(dataSourceWith({"results": <dynamic>[]}).getExchangeRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );
  } );

  group( 'QuoteDataSourceImpl.getCryptoPrice', () {
    test( 'should ask the ticker in the currency', () async {
      // Arrange
      final dataSource = dataSourceWith(cryptoBody());

      // Act
      await dataSource.getCryptoPrice("BTC", "BRL");

      // Assert
      final url = requests.single.url;
      expect(url.path, "/api/v2/crypto");
      expect(url.queryParameters, {"coin": "BTC", "currency": "BRL"});
    } );

    test( 'should return the price of the first coin', () async {
      // Arrange
      final dataSource = dataSourceWith(cryptoBody());

      // Act
      final result = await dataSource.getCryptoPrice("BTC", "BRL");

      // Assert
      expect(result.key, "BTC-BRL");
      expect(result.priceScaled, BigInt.parse("51234567000000"));
      expect(result.quotedAt, DateTime.utc(2026, 11, 19, 15, 30));
    } );

    test( 'should throw InvalidResponseExceptions when there is no coin', () async {
      // Act / Assert
      await expectLater(dataSourceWith({"coins": <dynamic>[]}).getCryptoPrice("BTC", "BRL"), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the price is zero', () async {
      // Arrange
      final body = cryptoBody();
      ( ( body["coins"] as List<dynamic> ).first as Map<String, dynamic> )["regularMarketPrice"] = 0;

      // Act / Assert
      await expectLater(dataSourceWith(body).getCryptoPrice("BTC", "BRL"), throwsA(isA<InvalidResponseExceptions>()));
    } );
  } );

  group( 'QuoteDataSourceImpl.getClosingRates', () {
    test( 'should ask every pair in the period', () async {
      // Arrange
      final dataSource = dataSourceWith(historicalBody());

      // Act
      await dataSource.getClosingRates(["USD-BRL", "EUR-BRL"], startDate: "2026-02-01", endDate: "2026-02-28");

      // Assert
      final url = requests.single.url;
      expect(url.path, "/api/v2/currency/historical");
      expect(url.queryParameters, {"currency": "USD-BRL,EUR-BRL", "startDate": "2026-02-01", "endDate": "2026-02-28"});
    } );

    test( 'should return the last observation of each pair and omit the pairs without observations', () async {
      // Arrange
      final dataSource = dataSourceWith(historicalBody());

      // Act
      final result = await dataSource.getClosingRates(["USD-BRL", "EUR-BRL"], startDate: "2026-02-01", endDate: "2026-02-28");

      // Assert
      expect(result, hasLength(1));
      expect(result.single.pair, "USD-BRL");
      expect(result.single.rateScaled, BigInt.from(570000000));
      expect(result.single.quotedAt, DateTime.utc(2026, 2, 27));
    } );

    test( 'should throw InvalidResponseExceptions when the json is not in the expected shape', () async {
      // Act / Assert
      await expectLater(
        dataSourceWith({"results": [{"fromCurrency": "USD"}]}).getClosingRates(["USD-BRL"], startDate: "2026-02-01", endDate: "2026-02-28"),
        throwsA(isA<InvalidResponseExceptions>()),
      );
    } );
  } );

  group( 'QuoteDataSourceImpl errors', () {
    for ( final status in [401, 403] ) {
      test( 'should throw UnauthorizedException when the Brapi answers $status', () async {
        // Act / Assert
        await expectLater(dataSourceWith({"error": true}, status: status).getExchangeRates(["USD-BRL"]), throwsA(isA<UnauthorizedException>()));
      } );
    }

    for ( final status in [400, 404, 429, 500, 503] ) {
      test( 'should throw ServerExceptions when the Brapi answers $status', () async {
        // Act / Assert
        await expectLater(dataSourceWith({"error": true}, status: status).getCryptoPrice("BTC", "BRL"), throwsA(isA<ServerExceptions>()));
      } );
    }

    test( 'should throw ServerExceptions on timeout', () async {
      // Act / Assert
      await expectLater(failingDataSource(TimeoutException("slow")).getExchangeRates(["USD-BRL"]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw ServerExceptions when the connection fails', () async {
      // Act / Assert
      await expectLater(failingDataSource(http.ClientException("offline")).getExchangeRates(["USD-BRL"]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the body is not json', () async {
      // Act / Assert
      await expectLater(dataSourceWith("<html>maintenance</html>").getExchangeRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should throw InvalidResponseExceptions when the body is a json list', () async {
      // Act / Assert
      await expectLater(dataSourceWith("[]").getExchangeRates(["USD-BRL"]), throwsA(isA<InvalidResponseExceptions>()));
    } );

    test( 'should keep the quote unavailable key as message', () async {
      // Act
      final error = await dataSourceWith({}, status: 500).getExchangeRates(["USD-BRL"]).then<Object?>((_) => null, onError: ( Object e ) => e);

      // Assert
      expect(( error as ServerExceptions? )?.message, "toast.error.quote_unavailable");
    } );
  } );
}
