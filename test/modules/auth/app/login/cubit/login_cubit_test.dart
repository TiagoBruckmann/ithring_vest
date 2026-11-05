import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/mocks.dart';
import '../../../../../helpers/secure_storage_mock.dart';

void main() {
  late MockAuthUseCase authUseCase;
  late MockUserMobx userMobx;

  setUp( () {
    authUseCase = MockAuthUseCase();
    userMobx = MockUserMobx();
  } );

  group( 'LoginCubit.fillFields', () {
    test( 'should fill only the remembered e-mail and never a password', () async {
      mockSecureStorage({"login_email": "murtagh@example.com"});

      final cubit = LoginCubit(authUseCase, userMobx);
      await cubit.fillFields();

      expect(cubit.emailController.text, "murtagh@example.com");
      expect(cubit.passwordController.text, isEmpty);
      await cubit.close();
    } );
  } );

  group( 'LoginCubit.validateFields', () {
    blocTest<LoginCubit, LoginState>(
      'emits the invalid fields error and does not call the login when the form is not valid',
      setUp: mockSecureStorage,
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        cubit.validateFields();
      },
      expect: () => [
        const LoginInitialState(error: "toast.error.invalid_fields_red_validations"),
      ],
      verify: ( _ ) => verifyNever(() => authUseCase.loginWithEmail(any(), any(), any())),
    );
  } );

  group( 'LoginCubit.forgotPassword', () {
    blocTest<LoginCubit, LoginState>(
      'emits [Loading, Initial(info)] when the reset e-mail is sent',
      setUp: () {
        mockSecureStorage();
        when(() => authUseCase.forgotPassword(any())).thenAnswer((_) async => right(null));
      },
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        await cubit.forgotPassword(" murtagh@example.com ");
      },
      expect: () => [
        const LoginLoadingState(),
        const LoginInitialState(info: "toast.success.password_reset_sent"),
      ],
      verify: ( _ ) => verify(() => authUseCase.forgotPassword("murtagh@example.com")).called(1),
    );

    blocTest<LoginCubit, LoginState>(
      'emits [Loading, Initial(error)] when the reset e-mail fails',
      setUp: () {
        mockSecureStorage();
        when(() => authUseCase.forgotPassword(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      },
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        await cubit.forgotPassword("murtagh@example.com");
      },
      expect: () => [
        const LoginLoadingState(),
        const LoginInitialState(error: "toast.error.server"),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'emits the e-mail error without calling Firebase when the e-mail is empty',
      setUp: mockSecureStorage,
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        await cubit.forgotPassword("  ");
      },
      expect: () => [
        const LoginInitialState(error: "validations.invalid.email"),
      ],
      verify: ( _ ) => verifyNever(() => authUseCase.forgotPassword(any())),
    );
  } );

  group( 'LoginCubit.togglePwdVisibility', () {
    blocTest<LoginCubit, LoginState>(
      'emits the password visible and then hidden again',
      setUp: mockSecureStorage,
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        cubit
          ..togglePwdVisibility()
          ..togglePwdVisibility();
      },
      expect: () => [
        const LoginInitialState(obscurePassword: false),
        const LoginInitialState(),
      ],
    );
  } );

  group( 'LoginCubit.toggleRemember', () {
    blocTest<LoginCubit, LoginState>(
      'emits only when the value changes',
      setUp: mockSecureStorage,
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        cubit
          ..toggleRemember(true)
          ..toggleRemember(false);
      },
      expect: () => [
        const LoginInitialState(rememberMe: false),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'restores remember me unchecked when it was saved as false',
      setUp: () => mockSecureStorage({"remember_login": "false"}),
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async => cubit.fillFields(),
      expect: () => [
        const LoginInitialState(rememberMe: false),
      ],
    );
  } );

  group( 'LoginCubit while loading', () {
    late Completer<Either<Failure, void>> completer;

    blocTest<LoginCubit, LoginState>(
      'ignores toggles, validation and new requests until the current request finishes',
      setUp: () {
        mockSecureStorage();
        completer = Completer<Either<Failure, void>>();
        when(() => authUseCase.forgotPassword(any())).thenAnswer((_) => completer.future);
      },
      build: () => LoginCubit(authUseCase, userMobx),
      act: ( cubit ) async {
        await cubit.fillFields();
        final request = cubit.forgotPassword("murtagh@example.com");
        cubit
          ..togglePwdVisibility()
          ..toggleRemember(false)
          ..validateFields();
        await cubit.forgotPassword("murtagh@example.com");
        completer.complete(right(null));
        await request;
      },
      expect: () => [
        const LoginLoadingState(),
        const LoginInitialState(info: "toast.success.password_reset_sent"),
      ],
      verify: ( _ ) => verify(() => authUseCase.forgotPassword(any())).called(1),
    );
  } );

  group( 'LoginSuccessState', () {
    test( 'should compare by the register status', () {
      expect(const LoginSuccessState(isRegisterFinished: true), const LoginSuccessState(isRegisterFinished: true));
      expect(const LoginSuccessState(isRegisterFinished: true), isNot(const LoginSuccessState(isRegisterFinished: false)));
    } );
  } );

  group( 'LoginCubit closed', () {
    test( 'should not emit when it is closed before the reset e-mail answer', () async {
      // Arrange
      mockSecureStorage();
      final completer = Completer<Either<Failure, void>>();
      when(() => authUseCase.forgotPassword(any())).thenAnswer((_) => completer.future);
      final cubit = LoginCubit(authUseCase, userMobx);
      await cubit.fillFields();
      final request = cubit.forgotPassword("murtagh@example.com");

      // Act
      await cubit.close();
      completer.complete(right(null));
      await request;

      // Assert
      expect(cubit.state, const LoginLoadingState());
    } );

    test( 'should not fill the fields when it is closed before the storage answers', () async {
      // Arrange
      mockSecureStorage({"login_email": "murtagh@example.com"});
      final cubit = LoginCubit(authUseCase, userMobx);

      // Act
      final closing = cubit.close();
      await cubit.fillFields();
      await closing;

      // Assert
      expect(cubit.state, const LoginInitialState());
    } );
  } );
}
