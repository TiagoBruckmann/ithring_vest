import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/auth/app/splash/cubit/splash_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../helpers/mocks.dart';

void main() {
  late MockAuthUseCase authUseCase;
  late MockUserMobx userMobx;

  setUpAll( () => registerFallbackValue(buildUser()) );

  setUp( () {
    authUseCase = MockAuthUseCase();
    userMobx = MockUserMobx();
    when(() => userMobx.setUser(any())).thenAnswer((_) {});
  } );

  group( 'SplashCubit', () {
    test( 'should start in the initial state', () {
      // Arrange
      when(() => authUseCase.verifyConnection()).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.unauthorized")));

      // Act
      final cubit = SplashCubit(authUseCase, userMobx);

      // Assert
      expect(cubit.state, const SplashInitialState());
    } );

    blocTest<SplashCubit, SplashCubitState>(
      'emits Unauthenticated and does not keep a user when there is no session',
      setUp: () => when(() => authUseCase.verifyConnection()).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.unauthorized"))),
      build: () => SplashCubit(authUseCase, userMobx),
      expect: () => [const SplashUnauthenticatedState()],
      verify: ( _ ) => verifyNever(() => userMobx.setUser(any())),
    );

    blocTest<SplashCubit, SplashCubitState>(
      'emits Authenticated(finished) and keeps the user when the register is finished',
      setUp: () => when(() => authUseCase.verifyConnection()).thenAnswer((_) async => right(buildUser())),
      build: () => SplashCubit(authUseCase, userMobx),
      expect: () => [const SplashAuthenticatedState(isRegisterFinished: true)],
      verify: ( _ ) => verify(() => userMobx.setUser(buildUser())).called(1),
    );

    blocTest<SplashCubit, SplashCubitState>(
      'emits Authenticated(not finished) when the register is incomplete',
      setUp: () => when(() => authUseCase.verifyConnection()).thenAnswer((_) async => right(buildUser(isRegisterFinished: false, stepMissing: "accounts"))),
      build: () => SplashCubit(authUseCase, userMobx),
      expect: () => [const SplashAuthenticatedState(isRegisterFinished: false)],
    );

    test( 'should not emit when it is closed before the session check finishes', () async {
      // Arrange
      when(() => authUseCase.verifyConnection()).thenAnswer((_) async => right(buildUser()));
      final cubit = SplashCubit(authUseCase, userMobx);
      final states = <SplashCubitState>[];
      final subscription = cubit.stream.listen(states.add);

      // Act
      await cubit.close();
      await Future<void>.delayed(Duration.zero);

      // Assert
      expect(states, isEmpty);
      verifyNever(() => userMobx.setUser(any()));
      await subscription.cancel();
    } );
  } );
}
