import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/settings/app/cubit/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockCoinUseCase coinUseCase;
  late MockUserUseCase userUseCase;
  late MockUserMobx userMobx;
  late MockAppInfo appInfo;

  final user = buildUser();
  final updated = user.copyWith(coin: usd);
  const coins = [brl, usd];
  const ready = SettingsSuccessState(coins: coins, version: "1.0.0");

  setUpAll( () {
    registerFallbackValue(buildUser());
    registerFallbackValue(brl);
  } );

  setUp( () {
    coinUseCase = MockCoinUseCase();
    userUseCase = MockUserUseCase();
    userMobx = MockUserMobx();
    appInfo = MockAppInfo();
    when(() => coinUseCase.getCoins()).thenAnswer((_) async => right(coins));
    when(() => appInfo.version()).thenAnswer((_) async => "1.0.0");
    when(() => userMobx.user).thenReturn(user);
    when(() => userMobx.setUser(any())).thenAnswer((_) {});
    when(() => userMobx.loadUserData(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
    when(() => userUseCase.updateMainCoin(any(), any())).thenAnswer((_) async => right(updated));
  } );

  SettingsCubit build() => SettingsCubit(coinUseCase, userUseCase, userMobx, appInfo);

  group( 'SettingsCubit.load', () {
    test( 'should start in the initial state', () {
      expect(build().state, const SettingsInitialState());
      expect(const SettingsInitialState().props, isEmpty);
    } );

    blocTest<SettingsCubit, SettingsState>(
      'emits the currencies and the version',
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [const SettingsLoadingState(), ready],
    );

    blocTest<SettingsCubit, SettingsState>(
      'emits the error when the currencies cannot be loaded',
      build: () {
        when(() => coinUseCase.getCoins()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return build();
      },
      act: ( cubit ) => cubit.load(),
      expect: () => [const SettingsLoadingState(), const SettingsErrorState("toast.error.server")],
    );
  } );

  group( 'SettingsCubit.changeCoin', () {
    blocTest<SettingsCubit, SettingsState>(
      'saves the currency, updates the user and reloads the user data',
      build: build,
      seed: () => ready,
      act: ( cubit ) => cubit.changeCoin(usd),
      expect: () => [
        ready.copyWith(isSaving: true),
        const SettingsMessageState(message: "toast.success.main_coin_updated", isError: false, id: 0),
        ready,
      ],
      verify: ( _ ) {
        verifyInOrder([
          () => userUseCase.updateMainCoin(user, usd),
          () => userMobx.setUser(updated),
          () => userMobx.loadUserData(forceRefresh: true),
        ]);
      },
    );

    blocTest<SettingsCubit, SettingsState>(
      'shows the failure and keeps the user when saving fails',
      build: () {
        when(() => userUseCase.updateMainCoin(any(), any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.same_main_coin")));
        return build();
      },
      seed: () => ready,
      act: ( cubit ) => cubit.changeCoin(brl),
      expect: () => [
        ready.copyWith(isSaving: true),
        const SettingsMessageState(message: "toast.error.same_main_coin", isError: true, id: 0),
        ready,
      ],
      verify: ( _ ) {
        verifyNever(() => userMobx.setUser(any()));
        verifyNever(() => userMobx.loadUserData(forceRefresh: any(named: "forceRefresh")));
      },
    );

    blocTest<SettingsCubit, SettingsState>(
      'ignores the change before the currencies are loaded',
      build: build,
      act: ( cubit ) => cubit.changeCoin(usd),
      expect: () => <SettingsState>[],
      verify: ( _ ) => verifyNever(() => userUseCase.updateMainCoin(any(), any())),
    );

    blocTest<SettingsCubit, SettingsState>(
      'ignores a second change while saving',
      build: build,
      seed: () => ready.copyWith(isSaving: true),
      act: ( cubit ) => cubit.changeCoin(usd),
      expect: () => <SettingsState>[],
    );

    test( 'should not emit after being closed', () async {
      // Arrange
      final cubit = build();
      await cubit.close();

      // Act
      await cubit.load();

      // Assert
      expect(cubit.state, const SettingsInitialState());
    } );
  } );

  group( 'SettingsState', () {
    test( 'should compare the states by their fields', () {
      expect(ready, const SettingsSuccessState(coins: [brl, usd], version: "1.0.0"));
      expect(ready.copyWith(), ready);
      expect(const SettingsErrorState("a"), isNot(const SettingsErrorState("b")));
      expect(
        const SettingsMessageState(message: "a", isError: false, id: 0),
        isNot(const SettingsMessageState(message: "a", isError: false, id: 1)),
      );
      expect(<CoinEntity>[...ready.coins], coins);
    } );
  } );
}
