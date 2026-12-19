import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockGoalUseCase goalUseCase;

  final brlAccount = sampleAccount(id: "account");
  final usdAccount = sampleAccount(id: "avenue", name: "Avenue", coin: usd);
  final accounts = [brlAccount, usdAccount];

  /// Goal of R$ 10.000,00 with R$ 500,00 a month, linked to [brlAccount].
  final goal = buildGoal(deadline: DateTime.utc(2027, 6, 30, 3));

  setUpAll( () {
    registerFallbackValue(buildGoal());
    registerFallbackValue(<String>[]);
  } );

  setUp( () {
    Session.user = buildUser();
    goalUseCase = MockGoalUseCase();
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  GoalFormCubit build() => GoalFormCubit(goalUseCase);

  GoalFormReadyState ready( GoalFormCubit cubit ) => cubit.state as GoalFormReadyState;

  GoalFormCubit loaded( { GoalEntity? edit, List<AccountEntity>? items } ) {
    return build()..load(accounts: items ?? accounts, goal: edit);
  }

  void stubCreate( Either<Failure, GoalEntity> response ) {
    when(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((_) async => response);
  }

  void stubUpdate( Either<Failure, void> response ) {
    when(() => goalUseCase.updateGoal(any())).thenAnswer((_) async => response);
  }

  void stubDelete( Either<Failure, void> response ) {
    when(() => goalUseCase.deleteGoal(any())).thenAnswer((_) async => response);
  }

  group( 'GoalFormCubit.load', () {
    test( 'should start in the initial state', () {
      expect(build().state, const GoalFormInitialState());
    } );

    test( 'should open a new goal with the first account, medium importance and empty values', () {
      // Act
      final cubit = loaded();

      // Assert
      final state = ready(cubit);
      expect(state.accounts, accounts);
      expect(state.account, brlAccount);
      expect(state.importance, GoalImportanceEnum.medium);
      expect(state.deadline, isNull);
      expect(state.isUpdating, isFalse);
      expect(state.isSaving, isFalse);
      expect(state.targetController.text, "R\$ 0,00");
      expect(state.contributionController.text, "R\$ 0,00");
      expect(cubit.nameController.text, isEmpty);
    } );

    test( 'should open a new goal without account when there is no active account', () {
      // Act
      final cubit = loaded(items: const []);

      // Assert
      expect(ready(cubit).account, isNull);
      expect(ready(cubit).accounts, isEmpty);
    } );

    test( 'should fill the form with the goal being edited', () {
      // Act
      final cubit = loaded(edit: goal);

      // Assert
      final state = ready(cubit);
      expect(cubit.nameController.text, "Trip");
      expect(state.account, brlAccount);
      expect(state.importance, GoalImportanceEnum.medium);
      expect(state.deadline, goal.deadline?.toLocal());
      expect(state.targetController.text, "R\$ 10.000,00");
      expect(state.contributionController.text, "R\$ 500,00");
      expect(state.isUpdating, isTrue);
    } );

    test( 'should edit a goal without deadline whose account is no longer active', () {
      // Act
      final cubit = loaded(edit: buildGoal(accountId: "inactive"));

      // Assert
      expect(ready(cubit).account, isNull);
      expect(ready(cubit).deadline, isNull);
      expect(ready(cubit).isUpdating, isTrue);
    } );
  } );

  group( 'GoalFormCubit.selectAccount', () {
    test( 'should change the account and keep the values with the mask of its currency', () {
      // Arrange
      final cubit = loaded();
      ready(cubit).targetController.updateValue(1500.5);
      ready(cubit).contributionController.updateValue(100);
      final oldTarget = ready(cubit).targetController;

      // Act
      cubit.selectAccount(usdAccount);

      // Assert
      final state = ready(cubit);
      expect(state.account, usdAccount);
      expect(state.targetController, isNot(same(oldTarget)));
      expect(state.targetController.text, "\$ 1,500.50");
      expect(state.contributionController.text, "\$ 100.00");
    } );

    test( 'should ignore the account change in the edition (the currency is the goal one)', () {
      // Arrange
      final cubit = loaded(edit: goal);
      final before = cubit.state;

      // Act
      cubit.selectAccount(usdAccount);

      // Assert
      expect(cubit.state, same(before));
    } );

    test( 'should ignore the account change before the form is ready', () {
      // Arrange
      final cubit = build();

      // Act
      cubit.selectAccount(usdAccount);

      // Assert
      expect(cubit.state, const GoalFormInitialState());
    } );
  } );

  group( 'GoalFormCubit.selectImportance', () {
    test( 'should change the importance', () {
      // Arrange
      final cubit = loaded();

      // Act
      cubit.selectImportance(GoalImportanceEnum.high);

      // Assert
      expect(ready(cubit).importance, GoalImportanceEnum.high);
    } );

    test( 'should ignore the importance before the form is ready', () {
      // Arrange
      final cubit = build();

      // Act
      cubit.selectImportance(GoalImportanceEnum.high);

      // Assert
      expect(cubit.state, const GoalFormInitialState());
    } );
  } );

  group( 'GoalFormCubit.selectDeadline', () {
    test( 'should set the deadline and remove it with null', () {
      // Arrange
      final cubit = loaded();
      final deadline = DateTime(2027, 3, 10);

      // Act / Assert
      cubit.selectDeadline(deadline);
      expect(ready(cubit).deadline, deadline);

      cubit.selectDeadline(null);
      expect(ready(cubit).deadline, isNull);
    } );

    test( 'should ignore the deadline before the form is ready', () {
      // Arrange
      final cubit = build();

      // Act
      cubit.selectDeadline(DateTime(2027));

      // Assert
      expect(cubit.state, const GoalFormInitialState());
    } );
  } );

  group( 'GoalFormCubit.validateName', () {
    test( 'should accept names from 3 to 50 characters, ignoring the spaces around them', () {
      // Arrange
      final cubit = build();

      // Act / Assert
      expect(cubit.validateName("  abc  "), isNull);
      expect(cubit.validateName("a" * 50), isNull);
      expect(cubit.validateName("  ab  "), "validations.invalid.goal_name");
      expect(cubit.validateName("a" * 51), "validations.invalid.goal_name");
      expect(cubit.validateName(""), "validations.invalid.goal_name");
    } );
  } );

  group( 'GoalFormCubit.save (create)', () {
    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, success] and create the goal with the currency of the account',
      build: () {
        stubCreate(right(goal));
        return loaded();
      },
      act: ( cubit ) async {
        cubit
          ..nameController.text = "Car"
          ..selectAccount(usdAccount)
          ..selectImportance(GoalImportanceEnum.high)
          ..selectDeadline(DateTime(2028, 1, 31));
        ready(cubit).targetController.updateValue(20000);
        ready(cubit).contributionController.updateValue(250.75);
        await cubit.save();
      },
      skip: 3,
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormSuccessState("toast.success.goal_created"),
      ],
      verify: ( _ ) {
        final captured = verify(() => goalUseCase.createGoal(captureAny(), activeAccountIds: captureAny(named: "activeAccountIds"))).captured;
        final created = captured.first as GoalEntity;
        expect(created.id, isEmpty);
        expect(created.name, "Car");
        expect(created.accountId, "avenue");
        expect(created.targetAmount, 2000000);
        expect(created.monthlyContribution, 25075);
        expect(created.importance, GoalImportanceEnum.high);
        expect(created.deadline, DateTime(2028, 1, 31).toUtc());
        expect(created.coinAcronym, "USD");
        expect(created.coinSymbol, "\$");
        expect(created.thousandSeparator, ",");
        expect(created.decimalSeparator, ".");
        expect(created.decimalPlaces, 2);
        expect(( captured.last as Iterable<String> ).toList(), ["account", "avenue"]);
      },
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should create a goal without deadline and copy empty currency fields as empty',
      build: () {
        stubCreate(right(goal));
        return build()..load(accounts: [const AccountEntity.empty()]);
      },
      act: ( cubit ) => cubit.save(),
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormSuccessState("toast.success.goal_created"),
      ],
      verify: ( _ ) {
        final created = verify(() => goalUseCase.createGoal(captureAny(), activeAccountIds: any(named: "activeAccountIds"))).captured.single as GoalEntity;
        expect(created.deadline, isNull);
        expect(created.coinAcronym, isEmpty);
        expect(created.coinSymbol, isEmpty);
      },
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, error, form] when the creation fails',
      build: () {
        stubCreate(left(ServerFailure("toast.error.server")));
        return loaded();
      },
      act: ( cubit ) async {
        await cubit.save();
        await cubit.save();
      },
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormErrorState(message: "toast.error.server", id: 0),
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isFalse),
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        // A new id, so the same message is shown again.
        const GoalFormErrorState(message: "toast.error.server", id: 1),
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isFalse),
      ],
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should not save without an account',
      build: () => loaded(items: const []),
      act: ( cubit ) => cubit.save(),
      expect: () => <GoalFormState>[],
      verify: ( _ ) => verifyNever(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))),
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should not save before the form is ready',
      build: build,
      act: ( cubit ) => cubit.save(),
      expect: () => <GoalFormState>[],
    );

    test( 'should not save twice while saving', () async {
      // Arrange
      final completer = Completer<Either<Failure, GoalEntity>>();
      when(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((_) => completer.future);
      final cubit = loaded();

      // Act
      final first = cubit.save();
      await cubit.save();
      completer.complete(right(goal));
      await first;

      // Assert
      verify(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).called(1);
      expect(cubit.state, const GoalFormSuccessState("toast.success.goal_created"));
      await cubit.close();
    } );

    test( 'should not emit after the cubit is closed', () async {
      // Arrange
      final completer = Completer<Either<Failure, GoalEntity>>();
      when(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((_) => completer.future);
      final cubit = loaded();
      final saving = cubit.save();

      // Act
      await cubit.close();
      completer.complete(right(goal));
      await saving;

      // Assert
      expect(cubit.isClosed, isTrue);
      expect(cubit.state, isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue));
    } );
  } );

  group( 'GoalFormCubit.save (update)', () {
    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, success] and update the goal keeping its account and currency',
      build: () {
        stubUpdate(right(null));
        return loaded(edit: goal);
      },
      act: ( cubit ) async {
        cubit
          ..nameController.text = "Trip to Japan"
          ..selectImportance(GoalImportanceEnum.low);
        ready(cubit).targetController.updateValue(12000);
        await cubit.save();
      },
      skip: 1,
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormSuccessState("toast.success.goal_updated"),
      ],
      verify: ( _ ) {
        final updated = verify(() => goalUseCase.updateGoal(captureAny())).captured.single as GoalEntity;
        final localDeadline = goal.deadline!.toLocal();
        expect(updated.id, goal.id);
        expect(updated.accountId, goal.accountId);
        expect(updated.name, "Trip to Japan");
        expect(updated.targetAmount, 1200000);
        expect(updated.monthlyContribution, 50000);
        expect(updated.importance, GoalImportanceEnum.low);
        expect(updated.deadline, DateTime(localDeadline.year, localDeadline.month, localDeadline.day).toUtc());
        expect(updated.coinAcronym, "BRL");
      },
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should remove the deadline of the goal',
      build: () {
        stubUpdate(right(null));
        return loaded(edit: goal);
      },
      act: ( cubit ) async {
        cubit.selectDeadline(null);
        await cubit.save();
      },
      skip: 1,
      expect: () => [
        isA<GoalFormReadyState>(),
        const GoalFormSuccessState("toast.success.goal_updated"),
      ],
      verify: ( _ ) {
        final updated = verify(() => goalUseCase.updateGoal(captureAny())).captured.single as GoalEntity;
        expect(updated.deadline, isNull);
      },
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, error, form] when the update fails',
      build: () {
        stubUpdate(left(ServerFailure("toast.error.server")));
        return loaded(edit: goal);
      },
      act: ( cubit ) => cubit.save(),
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormErrorState(message: "toast.error.server", id: 0),
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isFalse),
      ],
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should not update a goal whose account is no longer active',
      build: () => loaded(edit: buildGoal(accountId: "inactive")),
      act: ( cubit ) => cubit.save(),
      expect: () => <GoalFormState>[],
      verify: ( _ ) => verifyNever(() => goalUseCase.updateGoal(any())),
    );
  } );

  group( 'GoalFormCubit.delete', () {
    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, success] when the goal is deleted',
      build: () {
        stubDelete(right(null));
        return loaded(edit: goal);
      },
      act: ( cubit ) => cubit.delete(),
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormSuccessState("toast.success.goal_deleted"),
      ],
      verify: ( _ ) => verify(() => goalUseCase.deleteGoal(goal)).called(1),
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should emit [saving, error, form] when the deletion fails',
      build: () {
        stubDelete(left(ServerFailure("toast.error.server")));
        return loaded(edit: goal);
      },
      act: ( cubit ) => cubit.delete(),
      expect: () => [
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isTrue),
        const GoalFormErrorState(message: "toast.error.server", id: 0),
        isA<GoalFormReadyState>().having(( state ) => state.isSaving, "isSaving", isFalse),
      ],
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should not delete a goal that is being created',
      build: loaded,
      act: ( cubit ) => cubit.delete(),
      expect: () => <GoalFormState>[],
      verify: ( _ ) => verifyNever(() => goalUseCase.deleteGoal(any())),
    );

    blocTest<GoalFormCubit, GoalFormState>(
      'should not delete before the form is ready',
      build: build,
      act: ( cubit ) => cubit.delete(),
      expect: () => <GoalFormState>[],
    );

    test( 'should not delete while saving', () async {
      // Arrange
      final completer = Completer<Either<Failure, void>>();
      when(() => goalUseCase.deleteGoal(any())).thenAnswer((_) => completer.future);
      final cubit = loaded(edit: goal);

      // Act
      final first = cubit.delete();
      await cubit.delete();
      completer.complete(right(null));
      await first;

      // Assert
      verify(() => goalUseCase.deleteGoal(any())).called(1);
      await cubit.close();
    } );
  } );

  group( 'GoalFormCubit.close', () {
    test( 'should dispose the controllers, including the ones replaced by an account change', () async {
      // Arrange
      final cubit = loaded();
      final replaced = ready(cubit).targetController;
      cubit.selectAccount(usdAccount);
      final current = ready(cubit).targetController;

      // Act
      await cubit.close();

      // Assert
      expect(() => cubit.nameController.addListener(() {}), throwsFlutterError);
      expect(() => replaced.addListener(() {}), throwsFlutterError);
      expect(() => current.addListener(() {}), throwsFlutterError);
    } );
  } );

  group( 'GoalFormState', () {
    test( 'should compare the states by their fields', () {
      // Arrange
      final controller = MoneyMaskedTextController();
      addTearDown(controller.dispose);
      final state = GoalFormReadyState(accounts: accounts, importance: GoalImportanceEnum.medium, targetController: controller, contributionController: controller);

      // Assert
      expect(const GoalFormInitialState().props, isEmpty);
      expect(state.copyWith(), state);
      expect(state.copyWith(isSaving: true), isNot(state));
      expect(state.props, hasLength(8));
      expect(const GoalFormSuccessState("a"), const GoalFormSuccessState("a"));
      expect(const GoalFormErrorState(message: "a", id: 1), isNot(const GoalFormErrorState(message: "a", id: 2)));
    } );
  } );
}
