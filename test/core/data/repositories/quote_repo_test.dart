import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/crypto_price_model.dart';
import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';
import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  late MockQuoteDataSource dataSource;
  late QuoteRepoImpl repo;

  const key = "toast.error.quote_unavailable";

  final rate = ExchangeRateModel.fromEntity(buildRate("USD", "BRL", "5.25"));
  final price = CryptoPriceModel(ticker: "BTC", coinAcronym: "BRL", priceScaled: BigInt.from(100), quotedAt: quoteTime);

  /// Every exception the data source throws and the failure the repo must return.
  final Map<String, ( Exception, Matcher )> mapping = {
    "UnauthorizedException": ( UnauthorizedException(key), isA<UnauthorizedFailure>() ),
    "ServerExceptions": ( ServerExceptions(key), isA<ServerFailure>() ),
    "InvalidResponseExceptions": ( InvalidResponseExceptions(key), isA<InvalidResponseFailure>() ),
  };

  setUp( () {
    dataSource = MockQuoteDataSource();
    repo = QuoteRepoImpl(dataSource);
  } );

  group( 'QuoteRepoImpl.getExchangeRates', () {
    test( 'should return the rates of the data source', () async {
      // Arrange
      when(() => dataSource.getExchangeRates(["USD-BRL"])).thenAnswer((_) async => [rate]);

      // Act
      final result = await repo.getExchangeRates(["USD-BRL"]);

      // Assert
      expect(result.getRight().toNullable(), [rate]);
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getExchangeRates(any())).thenThrow(entry.$1);

        // Act
        final result = await repo.getExchangeRates(["USD-BRL"]);

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
        expect(result.getLeft().toNullable()?.message, key);
      } );
    });
  } );

  group( 'QuoteRepoImpl.getCryptoPrice', () {
    test( 'should return the price of the data source', () async {
      // Arrange
      when(() => dataSource.getCryptoPrice("BTC", "BRL")).thenAnswer((_) async => price);

      // Act
      final result = await repo.getCryptoPrice("BTC", "BRL");

      // Assert
      expect(result.getRight().toNullable(), price);
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getCryptoPrice(any(), any())).thenThrow(entry.$1);

        // Act
        final result = await repo.getCryptoPrice("BTC", "BRL");

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
      } );
    });
  } );

  group( 'QuoteRepoImpl.getClosingRates', () {
    test( 'should forward the period and return the rates of the data source', () async {
      // Arrange
      when(() => dataSource.getClosingRates(["USD-BRL"], startDate: "2026-02-01", endDate: "2026-02-28")).thenAnswer((_) async => [rate]);

      // Act
      final result = await repo.getClosingRates(["USD-BRL"], startDate: "2026-02-01", endDate: "2026-02-28");

      // Assert
      expect(result.getRight().toNullable(), [rate]);
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getClosingRates(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate"))).thenThrow(entry.$1);

        // Act
        final result = await repo.getClosingRates(["USD-BRL"], startDate: "2026-02-01", endDate: "2026-02-28");

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
      } );
    });
  } );
}
