import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/financial_strategy_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockUserUseCase userUseCase;
  late MockUserMobx userMobx;

  final user = buildUser();
  final saved = user.copyWith(financialBalance: const UserFinancialBalanceEntity(60, 25, 15));

  setUpAll( () {
    registerFallbackValue(buildUser());
    registerFallbackValue(UserFinancialBalanceEntity.default503020());
  } );

  setUp( () {
    userUseCase = MockUserUseCase();
    userMobx = MockUserMobx();
    when(() => userMobx.user).thenReturn(user);
    when(() => userMobx.setUser(any())).thenAnswer((_) {});
    when(() => userUseCase.updateFinancialBalance(any(), any())).thenAnswer((_) async => right(saved));
  } );

  FinancialStrategyCubit build() => FinancialStrategyCubit(userUseCase, userMobx);

  FinancialStrategyReadyState ready( UserFinancialBalanceEntity balance, { bool isSaving = false } ) {
    return FinancialStrategyReadyState(balance: balance, isSaving: isSaving);
  }

  group( 'FinancialStrategyCubit.load', () {
    test( 'should start in the initial state', () {
      expect(build().state, const FinancialStrategyInitialState());
      expect(const FinancialStrategyInitialState().props, isEmpty);
    } );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'emits the strategy of the signed in user',
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [ready(UserFinancialBalanceEntity.default503020())],
    );
  } );

  group( 'FinancialStrategyCubit groups', () {
    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'changes each group',
      build: build,
      act: ( cubit ) => cubit
        ..load()
        ..setEssential(60)
        ..setNonEssential(25)
        ..setInvestments(15),
      skip: 1,
      expect: () => [
        ready(const UserFinancialBalanceEntity(60, 30, 20)),
        ready(const UserFinancialBalanceEntity(60, 25, 20)),
        ready(const UserFinancialBalanceEntity(60, 25, 15)),
      ],
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'applies the recommended model',
      build: build,
      seed: () => ready(const UserFinancialBalanceEntity(70, 20, 10)),
      act: ( cubit ) => cubit.useRecommended(),
      expect: () => [ready(UserFinancialBalanceEntity.default503020())],
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'ignores changes before loading',
      build: build,
      act: ( cubit ) => cubit.setEssential(60),
      expect: () => <FinancialStrategyState>[],
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'ignores changes while saving',
      build: build,
      seed: () => ready(UserFinancialBalanceEntity.default503020(), isSaving: true),
      act: ( cubit ) => cubit.setEssential(60),
      expect: () => <FinancialStrategyState>[],
    );
  } );

  group( 'FinancialStrategyReadyState', () {
    test( 'should allow saving only a valid strategy that is not being saved', () {
      expect(ready(UserFinancialBalanceEntity.default503020()).canSave, isTrue);
      expect(ready(const UserFinancialBalanceEntity(60, 30, 20)).canSave, isFalse);
      expect(ready(UserFinancialBalanceEntity.default503020(), isSaving: true).canSave, isFalse);
    } );

    test( 'should compare the strategy by value', () {
      expect(ready(const UserFinancialBalanceEntity(50.0, 30.0, 20.0)), ready(UserFinancialBalanceEntity.default503020()));
    } );
  } );

  group( 'FinancialStrategyCubit.save', () {
    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'emits [Saving, Success] and updates the user in memory',
      build: build,
      seed: () => ready(const UserFinancialBalanceEntity(60, 25, 15)),
      act: ( cubit ) => cubit.save(),
      expect: () => [
        ready(const UserFinancialBalanceEntity(60, 25, 15), isSaving: true),
        const FinancialStrategySuccessState("toast.success.financial_strategy_updated"),
      ],
      verify: ( _ ) {
        verify(() => userUseCase.updateFinancialBalance(user, const UserFinancialBalanceEntity(60, 25, 15))).called(1);
        verify(() => userMobx.setUser(saved)).called(1);
      },
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'emits [Saving, Error, Ready] and keeps the strategy when saving fails',
      setUp: () => when(() => userUseCase.updateFinancialBalance(any(), any())).thenAnswer((_) async => left(ServerFailure("toast.error.server"))),
      build: build,
      seed: () => ready(const UserFinancialBalanceEntity(60, 25, 15)),
      act: ( cubit ) async {
        await cubit.save();
        await cubit.save();
      },
      expect: () => [
        ready(const UserFinancialBalanceEntity(60, 25, 15), isSaving: true),
        const FinancialStrategyErrorState(message: "toast.error.server", id: 0),
        ready(const UserFinancialBalanceEntity(60, 25, 15)),
        ready(const UserFinancialBalanceEntity(60, 25, 15), isSaving: true),
        const FinancialStrategyErrorState(message: "toast.error.server", id: 1),
        ready(const UserFinancialBalanceEntity(60, 25, 15)),
      ],
      verify: ( _ ) => verifyNever(() => userMobx.setUser(any())),
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'does not save a strategy that does not add up to 100%',
      build: build,
      seed: () => ready(const UserFinancialBalanceEntity(60, 30, 20)),
      act: ( cubit ) => cubit.save(),
      expect: () => <FinancialStrategyState>[],
      verify: ( _ ) => verifyNever(() => userUseCase.updateFinancialBalance(any(), any())),
    );

    blocTest<FinancialStrategyCubit, FinancialStrategyState>(
      'does not save before loading',
      build: build,
      act: ( cubit ) => cubit.save(),
      expect: () => <FinancialStrategyState>[],
      verify: ( _ ) => verifyNever(() => userUseCase.updateFinancialBalance(any(), any())),
    );

    test( 'should not emit after being closed while saving', () async {
      // Arrange
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => userUseCase.updateFinancialBalance(any(), any())).thenAnswer((_) => completer.future);
      final cubit = build()..load();
      final saving = cubit.save();

      // Act
      await cubit.close();
      completer.complete(right(saved));
      await saving;

      // Assert
      expect(cubit.state, ready(UserFinancialBalanceEntity.default503020(), isSaving: true));
    } );
  } );
}
