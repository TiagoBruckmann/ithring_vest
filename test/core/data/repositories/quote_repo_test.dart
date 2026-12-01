import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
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

  group( 'QuoteRepoImpl.getAvailablePairs', () {
    test( 'should return the pairs of the data source', () async {
      // Arrange
      when(() => dataSource.getAvailablePairs()).thenAnswer((_) async => {"USD-BRL"});

      // Act
      final result = await repo.getAvailablePairs();

      // Assert
      expect(result.getRight().toNullable(), {"USD-BRL"});
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getAvailablePairs()).thenThrow(entry.$1);

        // Act
        final result = await repo.getAvailablePairs();

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
        expect(result.getLeft().toNullable()?.message, key);
      } );
    });
  } );

  group( 'QuoteRepoImpl.getLastRates', () {
    test( 'should return the rates of the data source', () async {
      // Arrange
      when(() => dataSource.getLastRates(["USD-BRL"])).thenAnswer((_) async => [rate]);

      // Act
      final result = await repo.getLastRates(["USD-BRL"]);

      // Assert
      expect(result.getRight().toNullable(), [rate]);
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getLastRates(any())).thenThrow(entry.$1);

        // Act
        final result = await repo.getLastRates(["USD-BRL"]);

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
        expect(result.getLeft().toNullable()?.message, key);
      } );
    });
  } );

  group( 'QuoteRepoImpl.getClosingRate', () {
    test( 'should return the closing rate of the data source', () async {
      // Arrange
      when(() => dataSource.getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031")).thenAnswer((_) async => rate);

      // Act
      final result = await repo.getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031");

      // Assert
      expect(result.getRight().toNullable(), rate);
    } );

    test( 'should return no rate when the period has none', () async {
      // Arrange
      when(() => dataSource.getClosingRate(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate"))).thenAnswer((_) async => null);

      // Act
      final result = await repo.getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031");

      // Assert
      expect(result.isRight(), isTrue);
      expect(result.getRight().toNullable(), isNull);
    } );

    mapping.forEach(( name, entry ) {
      test( 'should return the mapped failure when the data source throws $name', () async {
        // Arrange
        when(() => dataSource.getClosingRate(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate"))).thenThrow(entry.$1);

        // Act
        final result = await repo.getClosingRate("USD-BRL", startDate: "20261001", endDate: "20261031");

        // Assert
        expect(result.getLeft().toNullable(), entry.$2);
        expect(result.getLeft().toNullable()?.message, key);
      } );
    });
  } );
}
