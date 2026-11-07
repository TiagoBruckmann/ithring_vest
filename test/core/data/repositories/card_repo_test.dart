import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockCardDataSource dataSource;
  late CardRepoImpl repo;

  final card = CardModel.fromJson(cardJson(id: "visa"));

  setUpAll( () {
    registerFallbackValue(CardModel.fromEntity(const CardEntity.empty()));
  } );

  setUp( () {
    dataSource = MockCardDataSource();
    repo = CardRepoImpl(dataSource);
  } );

  group( 'CardRepoImpl.getCards', () {
    test( 'should return the cards of the data source', () async {
      when(() => dataSource.getCards()).thenAnswer((_) async => [card]);

      final result = await repo.getCards();

      expect(result.getRight().toNullable(), [card]);
    } );
  } );

  group( 'CardRepoImpl.createCard', () {
    test( 'should keep the card id and pass the register status', () async {
      // Arrange
      when(() => dataSource.createCard(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async {});

      // Act
      final result = await repo.createCard(card, userStatus: {"step_missing": ""});

      // Assert
      expect(result.getRight().toNullable()?.id, "visa");
      expect(result.getRight().toNullable()?.valueLimitInCents, 100000);
      verify(() => dataSource.createCard(any(), userStatus: {"step_missing": ""})).called(1);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.createCard(any(), userStatus: any(named: "userStatus"))).thenThrow(ServerExceptions("toast.error.server"));

      final result = await repo.createCard(card);

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CardRepoImpl.updateCard', () {
    test( 'should return Right when the card is updated', () async {
      when(() => dataSource.updateCard(any())).thenAnswer((_) async {});

      final result = await repo.updateCard({"id": "visa", "is_active": false});

      expect(result.isRight(), isTrue);
      verify(() => dataSource.updateCard({"id": "visa", "is_active": false})).called(1);
    } );
  } );

  group( 'CardRepoImpl.deleteCard', () {
    test( 'should return Right when the card is deleted', () async {
      when(() => dataSource.deleteCard(any())).thenAnswer((_) async {});

      final result = await repo.deleteCard("visa");

      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteCard("visa")).called(1);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.deleteCard(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.deleteCard("visa");

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
