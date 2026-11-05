import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/coin_model.dart';
import 'package:ithring_vest/core/data/repositories/coin_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late MockCoinDataSource dataSource;
  late CoinRepoImpl repo;

  setUp( () {
    dataSource = MockCoinDataSource();
    repo = CoinRepoImpl(dataSource);
  } );

  group( 'CoinRepoImpl.getCoins', () {
    test( 'should return the coins of the data source', () async {
      // Arrange
      final coins = [CoinModel.fromJson(coinJson("BRL")), CoinModel.fromJson(coinJson("JPY", decimalPlaces: 0))];
      when(() => dataSource.getCoins()).thenAnswer((_) async => coins);

      // Act
      final result = await repo.getCoins();

      // Assert
      expect(result.getRight().toNullable(), coins);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.getCoins()).thenThrow(ServerExceptions("PERMISSION_DENIED"));

      final result = await repo.getCoins();

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
