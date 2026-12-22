import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockUserRepo repo;
  late UserUseCase useCase;

  setUp( () {
    repo = MockUserRepo();
    useCase = UserUseCase(repo);
  } );

  group( 'UserUseCase.finishRegister', () {
    test( 'should finish the register in Firestore and return the updated user', () async {
      when(() => repo.updateUser(any())).thenAnswer((_) async => right(null));
      final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);

      final result = await useCase.finishRegister(user);

      final json = verify(() => repo.updateUser(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["is_register_finished"], isTrue);
      expect(result.getOrElse((_) => user).isRegisterFinished, isTrue);
    } );

    test( 'should return the failure without changing the user', () async {
      when(() => repo.updateUser(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      final result = await useCase.finishRegister(buildUser(isRegisterFinished: false));

      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'UserUseCase.updateFinancialBalance', () {
    test( 'should save the strategy and return the user with it', () async {
      // Arrange
      when(() => repo.updateUser(any())).thenAnswer((_) async => right(null));
      const balance = UserFinancialBalanceEntity(60, 25, 15);

      // Act
      final result = await useCase.updateFinancialBalance(buildUser(), balance);

      // Assert
      final json = verify(() => repo.updateUser(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["financial_balance"], {"essential_expenses": 60, "non_essential_expenses": 25, "investments": 15});
      expect(result.getRight().toNullable()?.financialBalance, balance);
    } );

    test( 'should refuse a strategy that does not add up to 100% without saving', () async {
      // Act
      final result = await useCase.updateFinancialBalance(buildUser(), const UserFinancialBalanceEntity(60, 30, 20));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.invalid_financial_strategy"));
      verifyNever(() => repo.updateUser(any()));
    } );

    test( 'should refuse a group out of 0%..100% without saving', () async {
      // Act
      final result = await useCase.updateFinancialBalance(buildUser(), const UserFinancialBalanceEntity(110, -10, 0));

      // Assert
      expect(result.getLeft().toNullable(), isA<BusinessRuleFailure>());
      verifyNever(() => repo.updateUser(any()));
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.updateUser(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.updateFinancialBalance(buildUser(), UserFinancialBalanceEntity.default503020());

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'UserUseCase.updateMainCoin', () {
    test( 'should save only the currency of the user and return the user with it', () async {
      // Arrange
      when(() => repo.updateUser(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateMainCoin(buildUser(), usd);

      // Assert
      final json = verify(() => repo.updateUser(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["coin_acronym"], "USD");
      expect(json["decimal_separator"], ".");
      expect(result.getRight().toNullable()?.coinAcronym, "USD");
      expect(result.getRight().toNullable()?.coinSymbol, "\$");
    } );

    test( 'should refuse the current currency (by the ISO code) without saving', () async {
      // Act
      final result = await useCase.updateMainCoin(buildUser(), brl);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.same_main_coin"));
      verifyNever(() => repo.updateUser(any()));
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.updateUser(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.updateMainCoin(buildUser(), usd);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );
}
