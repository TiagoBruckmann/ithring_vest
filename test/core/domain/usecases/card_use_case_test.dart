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

  CardEntity buildCard({ int closedDate = 3, int dueDate = 10, String valueLimit = "R\$ 1.000,00", String valueSpent = "R\$ 250,00" }) {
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
    );
  }

  setUpAll( () {
    registerFallbackValue(buildCard());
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
