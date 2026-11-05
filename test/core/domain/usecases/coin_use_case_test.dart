import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/domain_mocks.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';

void main() {
  late MockCoinRepo repo;
  late CoinUseCase useCase;

  setUp( () {
    repo = MockCoinRepo();
    useCase = CoinUseCase(repo);
  } );

  group( 'CoinUseCase.getCoins', () {
    test( 'should return the default currencies', () async {
      // Arrange
      when(() => repo.getCoins()).thenAnswer((_) async => right([brl, usd, jpy]));

      // Act
      final result = await useCase.getCoins();

      // Assert
      expect(result.getOrElse((_) => []), [brl, usd, jpy]);
    } );

    test( 'should return the repo failure', () async {
      // Arrange
      when(() => repo.getCoins()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.getCoins();

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
