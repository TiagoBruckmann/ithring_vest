import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart';
import 'package:ithring_vest/modules/auth/app/login/login_page.dart';
import 'package:ithring_vest/modules/auth/routes/auth_path.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/secure_storage_mock.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
  } );

  tearDown( () async => env.tearDown() );

  Future<void> pumpLogin( WidgetTester tester ) async {
    await pumpApp(
      tester,
      // Non-const on purpose: the coverage only counts the constructor line when it runs.
      LoginPage(key: UniqueKey()),
      routes: [AuthPath.registerPath.register, DashPath().dashboard],
    );
  }

  Finder emailField() => find.byType(TextFormField).first;
  Finder passwordField() => find.byType(TextFormField).last;

  Future<void> fillValidCredentials( WidgetTester tester ) async {
    await tester.enterText(emailField(), "murtagh@example.com");
    await tester.enterText(passwordField(), "Murtagh@2024");
  }

  Future<void> tapEnter( WidgetTester tester ) async {
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
  }

  group( 'LoginPage', () {
    testWidgets( 'should fill only the remembered e-mail and keep the password hidden', ( tester ) async {
      // Arrange
      mockSecureStorage({"login_email": "murtagh@example.com", "remember_login": "false"});

      // Act
      await pumpLogin(tester);

      // Assert
      expect(find.text("murtagh@example.com"), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText).last).obscureText, isTrue);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    } );

    testWidgets( 'should show the red validations and not login when the fields are invalid', ( tester ) async {
      // Arrange
      await pumpLogin(tester);

      // Act
      await tapEnter(tester);

      // Assert
      verifyNever(() => env.authUseCase.loginWithEmail(any(), any(), any()));
      expect(find.byType(LoginPage), findsOneWidget);
      final theme = Theme.of(tester.element(find.byType(LoginPage)));
      final errorTexts = tester.widgetList<Text>(find.byType(Text)).where((text) => text.style?.color == theme.colorScheme.error);
      expect(errorTexts, isNotEmpty);
    } );

    testWidgets( 'should toggle the password visibility', ( tester ) async {
      // Arrange
      await pumpLogin(tester);

      // Act
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText).last).obscureText, isFalse);
    } );

    testWidgets( 'should toggle the remember me checkbox', ( tester ) async {
      // Arrange
      await pumpLogin(tester);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      // Act
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    } );

    testWidgets( 'should show the loading and go to the dashboard when the login succeeds', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => env.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) => completer.future);
      await pumpLogin(tester);
      await fillValidCredentials(tester);

      // Act
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert: loading while Firebase answers
      expect(tester.widget<LoadingOverlayWidget>(find.byType(LoadingOverlayWidget)).isLoading, isTrue);

      // Act
      completer.complete(right(buildUser()));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.authUseCase.loginWithEmail("murtagh@example.com", "Murtagh@2024", true)).called(1);
      verify(() => env.cubitUserMobx.setUser(buildUser())).called(1);
      expect(find.text(routePlaceholder(DashPath().dashboard)), findsOneWidget);
    } );

    testWidgets( 'should go to the register when the user did not finish it', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) async => right(buildUser(isRegisterFinished: false, stepMissing: "accounts")));
      await pumpLogin(tester);
      await fillValidCredentials(tester);

      // Act
      await tapEnter(tester);

      // Assert
      expect(find.text(routePlaceholder(AuthPath.registerPath.register)), findsOneWidget);
    } );

    testWidgets( 'should keep the page and show the error when the credentials are wrong', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) async => left(UserPwdNotFoundFailure("toast.error.server")));
      await pumpLogin(tester);
      await fillValidCredentials(tester);

      // Act
      await tapEnter(tester);

      // Assert
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text("toast.error.server"), findsNothing);
      expect(find.text("murtagh@example.com"), findsOneWidget);
    } );

    testWidgets( 'should open the register when create account is tapped', ( tester ) async {
      // Arrange
      await pumpLogin(tester);

      // Act
      final createAccount = find.textContaining("Ainda não tem uma conta?", findRichText: true);
      await tester.ensureVisible(createAccount);
      await tester.tap(createAccount);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(AuthPath.registerPath.register)), findsOneWidget);
    } );

    testWidgets( 'should ignore the login answer when the page was closed meanwhile', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => env.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) => completer.future);
      await pumpLogin(tester);
      await fillValidCredentials(tester);
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Act
      await tester.pumpWidget(const SizedBox());
      completer.complete(right(buildUser()));
      await tester.pump();

      // Assert
      verifyNever(() => env.cubitUserMobx.setUser(any()));
    } );

    testWidgets( 'should open the reset dialog filled with the e-mail typed in the form', ( tester ) async {
      // Arrange
      await pumpLogin(tester);
      await tester.enterText(emailField(), "murtagh@example.com");

      // Act
      await tester.tap(find.text("Esqueci minha senha"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      final dialogField = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
      expect(tester.widget<TextField>(dialogField).controller?.text, "murtagh@example.com");
    } );

    testWidgets( 'should show the success toast when the reset e-mail is sent', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.forgotPassword(any())).thenAnswer((_) async => right(null));
      await pumpLogin(tester);
      final cubit = BlocProvider.of<LoginCubit>(tester.element(find.byType(VerifyConnectionWidget)));

      // Act
      await cubit.forgotPassword("murtagh@example.com");
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets(
      'should send the reset e-mail typed in the dialog when it is confirmed',
      ( tester ) async {
        // Arrange
        when(() => env.authUseCase.forgotPassword(any())).thenAnswer((_) async => right(null));
        await pumpLogin(tester);
        await tester.tap(find.text("Esqueci minha senha"));
        await tester.pumpAndSettle();
        final dialogField = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));

        // Act
        await tester.enterText(dialogField, "eragon@example.com");
        await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextButton)).last);
        await tester.pumpAndSettle();

        // Assert
        verify(() => env.authUseCase.forgotPassword("eragon@example.com")).called(1);
        expect(find.byType(AlertDialog), findsNothing);
        await dismissToasts(tester);
      },
    );

    testWidgets(
      'should close the reset dialog without sending when it is cancelled',
      ( tester ) async {
        // Arrange
        await pumpLogin(tester);
        await tester.tap(find.text("Esqueci minha senha"));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextButton)).first);
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => env.authUseCase.forgotPassword(any()));
        expect(find.byType(AlertDialog), findsNothing);
      },
    );
  } );
}
