import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockCardRepo repo;
  late CardUseCase useCase;

  CardEntity buildCard({ int closedDate = 3, int dueDate = 10, String valueLimit = "R\$ 1.000,00", String valueSpent = "R\$ 250,00", bool isActive = true }) {
    return CardEntity(
      name: "Card",
      accountId: "account",
      coinAcronym: "BRL",
      coinSymbol: "R\$",
      thousandSeparator: ".",
      decimalSeparator: ",",
      instatementAmount: "R\$ 0,00",
      valueLimit: valueLimit,
      valueSpent: valueSpent,
      percentage: "0.00%",
      closedDate: closedDate,
      dueDate: dueDate,
      decimalPlaces: 2,
      isActive: isActive,
    );
  }

  setUpAll( () {
    registerFallbackValue(buildCard());
    registerFallbackValue(<String, dynamic>{});
  } );

  setUp( () {
    repo = MockCardRepo();
    useCase = CardUseCase(repo);
  } );

  group( 'CardUseCase dates', () {
    test( 'should only accept a closing day before the due day', () {
      expect(useCase.isValidDates(buildCard()), isTrue);
      expect(useCase.isValidDates(buildCard(closedDate: 10)), isFalse);
      expect(useCase.isValidDates(buildCard(closedDate: 25, dueDate: 5)), isFalse);
    } );

    test( 'should not save a card with invalid dates', () async {
      final result = await useCase.createCard(buildCard(closedDate: 25, dueDate: 5), user: buildUser());

      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.invalid_dates"));
      verifyNever(() => repo.createCard(any(), userStatus: any(named: "userStatus")));
    } );
  } );

  group( 'CardUseCase.createCard', () {
    test( 'should finish the register in the same write when the user is in the credit card step', () async {
      final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);
      when(() => repo.createCard(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => right(buildCard()));

      await useCase.createCard(buildCard(), user: user);

      final status = verify(() => repo.createCard(any(), userStatus: captureAny(named: "userStatus"))).captured.single as Map<String, dynamic>;
      expect(status["is_register_finished"], isTrue);
    } );

    test( 'should not touch the user status outside the register', () async {
      // Arrange
      when(() => repo.createCard(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => right(buildCard()));

      // Act
      await useCase.createCard(buildCard(), user: buildUser());

      // Assert
      final status = verify(() => repo.createCard(any(), userStatus: captureAny(named: "userStatus"))).captured.single;
      expect(status, isNull);
    } );
  } );

  group( 'CardUseCase.getCards', () {
    test( 'should return the repo cards', () async {
      // Arrange
      when(() => repo.getCards()).thenAnswer((_) async => right([buildCard()]));

      // Act
      final result = await useCase.getCards();

      // Assert
      expect(result.getOrElse((_) => []), [buildCard()]);
    } );

    test( 'should return the repo failure', () async {
      // Arrange
      when(() => repo.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.getCards();

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CardUseCase.updateCard', () {
    test( 'should not update a card with invalid dates', () async {
      // Act
      final result = await useCase.updateCard(buildCard(closedDate: 10));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.invalid_dates"));
      verifyNever(() => repo.updateCard(any()));
    } );

    test( 'should not activate a card linked to an inactive account', () async {
      // Act
      final result = await useCase.updateCard(buildCard(), isAccountBlocked: true);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.card_inactive_account"));
      verifyNever(() => repo.updateCard(any()));
    } );

    test( 'should keep a blocked card of an inactive account editable', () async {
      // Arrange
      when(() => repo.updateCard(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateCard(buildCard(isActive: false), isAccountBlocked: true);

      // Assert
      expect(result.isRight(), isTrue);
      final json = verify(() => repo.updateCard(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["is_active"], isFalse);
    } );

    test( 'should update with the amounts in minor units, without the spent value', () async {
      // Arrange
      when(() => repo.updateCard(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateCard(buildCard());

      // Assert
      expect(result.isRight(), isTrue);
      final json = verify(() => repo.updateCard(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["value_limit"], 100000);
      // The spent value and the percentage are left to the data source (they may have changed).
      expect(json.containsKey("value_spent"), isFalse);
      expect(json.containsKey("percentage"), isFalse);
    } );
  } );

  group( 'CardUseCase.deleteCard', () {
    test( 'should not delete a card with spending', () async {
      // Act
      final result = await useCase.deleteCard(buildCard(valueSpent: "R\$ 0,01"));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.card_with_expense"));
      verifyNever(() => repo.deleteCard(any()));
    } );

    test( 'should delete a card without spending', () async {
      // Arrange
      final card = CardEntity(
        id: "card",
        name: "Card",
        accountId: "account",
        coinAcronym: "BRL",
        coinSymbol: "R\$",
        thousandSeparator: ".",
        decimalSeparator: ",",
        instatementAmount: "R\$ 0,00",
        valueLimit: "R\$ 1.000,00",
        valueSpent: "R\$ 0,00",
        percentage: "0.00%",
        closedDate: 3,
        dueDate: 10,
        decimalPlaces: 2,
      );
      when(() => repo.deleteCard("card")).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.deleteCard(card);

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.deleteCard("card")).called(1);
    } );

    test( 'should return the repo failure', () async {
      // Arrange
      when(() => repo.deleteCard(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.deleteCard(buildCard(valueSpent: "R\$ 0,00"));

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CardEntity amounts', () {
    test( 'should calculate the used percentage from limit and spent (x100 scale)', () {
      expect(buildCard().usedPercentage, 2500);
      expect(buildCard(valueLimit: "R\$ 0,00").usedPercentage, 0);
    } );

    test( 'should persist amounts parsed with the card currency separators', () {
      final usdCard = CardEntity(
        name: "Card",
        accountId: "account",
        coinAcronym: "USD",
        coinSymbol: "\$",
        thousandSeparator: ",",
        decimalSeparator: ".",
        instatementAmount: "\$ 0.00",
        valueLimit: "\$ 1,000.50",
        valueSpent: "\$ 0.00",
        percentage: "0.00%",
        closedDate: 3,
        dueDate: 10,
        decimalPlaces: 2,
      );

      expect(usdCard.updateAmountJson()["value_limit"], 100050);
    } );
  } );
}
