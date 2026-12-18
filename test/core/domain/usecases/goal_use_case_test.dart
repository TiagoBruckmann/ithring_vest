import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/repositories/goal_repo.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';

class _MockGoalRepo extends Mock implements GoalRepo {}

void main() {
  // Local "now": the deadline rule compares local days.
  final now = DateTime(2026, 11, 19, 10, 30);
  const accountIds = ["account", "other"];

  late _MockGoalRepo repo;
  late GoalUseCase useCase;

  GoalEntity goal({
    String id = "goal",
    String name = "Trip",
    String accountId = "account",
    int targetAmount = 500000,
    int monthlyContribution = 0,
    DateTime? deadline,
  }) {
    return GoalEntity(
      id: id,
      name: name,
      accountId: accountId,
      targetAmount: targetAmount,
      importance: GoalImportanceEnum.high,
      coinAcronym: "BRL",
      coinSymbol: "R\$",
      thousandSeparator: ".",
      decimalSeparator: ",",
      decimalPlaces: 2,
      monthlyContribution: monthlyContribution,
      deadline: deadline,
    );
  }

  setUpAll( () {
    registerFallbackValue(goal());
    registerFallbackValue(DateTime.utc(2000));
  } );

  setUp( () {
    repo = _MockGoalRepo();
    useCase = GoalUseCase(repo, FixedClock(now));
  } );

  group( 'GoalUseCase.validate', () {
    test( 'should accept a valid goal', () {
      // Act / Assert
      expect(useCase.validate(goal(monthlyContribution: 1000, deadline: DateTime(2026, 11, 20)), activeAccountIds: accountIds), isNull);
      expect(useCase.validate(goal(deadline: DateTime.utc(2027, 1, 1, 12)), activeAccountIds: accountIds), isNull);
    } );

    test( 'should reject a name shorter than 3 or longer than 50 characters (trimmed)', () {
      // Act / Assert
      expect(useCase.validate(goal(name: "ab"), activeAccountIds: accountIds), "validations.invalid.goal_name");
      expect(useCase.validate(goal(name: "  ab  "), activeAccountIds: accountIds), "validations.invalid.goal_name");
      expect(useCase.validate(goal(name: "a" * 51), activeAccountIds: accountIds), "validations.invalid.goal_name");
      expect(useCase.validate(goal(name: "abc"), activeAccountIds: accountIds), isNull);
      expect(useCase.validate(goal(name: " ${"a" * 50} "), activeAccountIds: accountIds), isNull);
    } );

    test( 'should reject a target of zero, negative or above the maximum amount', () {
      // Act / Assert
      expect(useCase.validate(goal(targetAmount: 0), activeAccountIds: accountIds), "validations.invalid.goal_target");
      expect(useCase.validate(goal(targetAmount: -1), activeAccountIds: accountIds), "validations.invalid.goal_target");
      expect(useCase.validate(goal(targetAmount: CoinFormatter.maxAmountInCents + 1), activeAccountIds: accountIds), "validations.invalid.goal_target");
      expect(useCase.validate(goal(targetAmount: CoinFormatter.maxAmountInCents), activeAccountIds: accountIds), isNull);
      expect(useCase.validate(goal(targetAmount: 1), activeAccountIds: accountIds), isNull);
    } );

    test( 'should reject a negative contribution or one above the maximum amount', () {
      // Act / Assert
      expect(useCase.validate(goal(monthlyContribution: -1), activeAccountIds: accountIds), "validations.invalid.goal_contribution");
      expect(useCase.validate(goal(monthlyContribution: CoinFormatter.maxAmountInCents + 1), activeAccountIds: accountIds), "validations.invalid.goal_contribution");
      expect(useCase.validate(goal(monthlyContribution: CoinFormatter.maxAmountInCents), activeAccountIds: accountIds), isNull);
    } );

    test( 'should reject an account that is not active', () {
      // Act / Assert
      expect(useCase.validate(goal(accountId: "blocked"), activeAccountIds: accountIds), "validations.invalid.goal_account");
      expect(useCase.validate(goal(), activeAccountIds: const []), "validations.invalid.goal_account");
    } );

    test( 'should reject a deadline today or in the past', () {
      // Act / Assert
      expect(useCase.validate(goal(deadline: DateTime(2026, 11, 19)), activeAccountIds: accountIds), "validations.invalid.goal_deadline");
      expect(useCase.validate(goal(deadline: DateTime(2026, 11, 19, 23, 59)), activeAccountIds: accountIds), "validations.invalid.goal_deadline");
      expect(useCase.validate(goal(deadline: DateTime(2026, 11, 18)), activeAccountIds: accountIds), "validations.invalid.goal_deadline");
      expect(useCase.validate(goal(deadline: DateTime(2020)), activeAccountIds: accountIds), "validations.invalid.goal_deadline");
    } );

    test( 'should report the first problem only (name before target)', () {
      // Act / Assert
      expect(useCase.validate(goal(name: "", targetAmount: 0, accountId: "blocked"), activeAccountIds: accountIds), "validations.invalid.goal_name");
    } );
  } );

  group( 'GoalUseCase.getGoals', () {
    test( 'should return the goals of the repo', () async {
      // Arrange
      when(() => repo.getGoals()).thenAnswer((_) async => right([goal()]));

      // Act
      final result = await useCase.getGoals();

      // Assert
      expect(result.getRight().toNullable(), [goal()]);
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.getGoals()).thenAnswer((_) async => left(ServerFailure("error")));

      // Act
      final result = await useCase.getGoals();

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'GoalUseCase.createGoal', () {
    test( 'should save the goal with the trimmed name and the current time', () async {
      // Arrange
      final created = goal(id: "new_id");
      when(() => repo.createGoal(any(), now: any(named: "now"))).thenAnswer((_) async => right(created));

      // Act
      final result = await useCase.createGoal(goal(name: "  Trip  "), activeAccountIds: accountIds);

      // Assert
      expect(result.getRight().toNullable(), created);
      verify(() => repo.createGoal(goal(), now: now)).called(1);
    } );

    test( 'should return a BusinessRuleFailure without saving an invalid goal', () async {
      // Act
      final result = await useCase.createGoal(goal(accountId: "blocked"), activeAccountIds: accountIds);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.goal_account"));
      verifyNever(() => repo.createGoal(any(), now: any(named: "now")));
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.createGoal(any(), now: any(named: "now"))).thenAnswer((_) async => left(UnauthorizedFailure("unauthorized")));

      // Act
      final result = await useCase.createGoal(goal(), activeAccountIds: accountIds);

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );

  group( 'GoalUseCase.updateGoal', () {
    test( 'should save the goal with the trimmed name and the current time', () async {
      // Arrange
      when(() => repo.updateGoal(any(), now: any(named: "now"))).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateGoal(goal(name: " Trip "));

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.updateGoal(goal(), now: now)).called(1);
    } );

    test( 'should not validate the account again (it may have been deactivated)', () async {
      // Arrange
      when(() => repo.updateGoal(any(), now: any(named: "now"))).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateGoal(goal(accountId: "deactivated"));

      // Assert
      expect(result.isRight(), isTrue);
    } );

    test( 'should return a BusinessRuleFailure without saving an invalid goal', () async {
      // Act
      final result = await useCase.updateGoal(goal(deadline: DateTime(2026)));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.goal_deadline"));
      verifyNever(() => repo.updateGoal(any(), now: any(named: "now")));
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.updateGoal(any(), now: any(named: "now"))).thenAnswer((_) async => left(ServerFailure("error")));

      // Act
      final result = await useCase.updateGoal(goal());

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'GoalUseCase.deleteGoal', () {
    test( 'should delete the goal by id', () async {
      // Arrange
      when(() => repo.deleteGoal(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.deleteGoal(goal(id: "to_delete"));

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.deleteGoal("to_delete")).called(1);
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.deleteGoal(any())).thenAnswer((_) async => left(GeneralFailure("error")));

      // Act
      final result = await useCase.deleteGoal(goal());

      // Assert
      expect(result.getLeft().toNullable(), isA<GeneralFailure>());
    } );
  } );
}
