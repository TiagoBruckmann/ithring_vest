import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
  } );

  tearDown( () => app.dispose() );

  Future<void> openLoginPage( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.text(tr("pages.login.presentation.have_account")));
  }

  Future<void> fillCredentials( WidgetTester tester, { String email = testEmail, String password = testPassword } ) async {
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tester.pumpAndSettle();
  }

  Finder enterButton() => find.widgetWithText(ElevatedButton, tr("pages.login.login.enter_button"));

  group( 'Login flow', () {
    testWidgets( 'should open the presentation when there is no saved session', ( tester ) async {
      // Act
      await pumpIthringVestApp(tester);

      // Assert
      expect(find.text(tr("pages.login.presentation.create_account")), findsOneWidget);
      expect(find.text(tr("pages.login.presentation.have_account")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should go from the presentation to the dashboard when the login succeeds', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) async => right(buildUser()));

      // Act
      await openLoginPage(tester);
      expect(find.text(tr("pages.login.login.welcome")), findsOneWidget);
      await fillCredentials(tester);
      await tapVisible(tester, enterButton());

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      expect(Session.user.id, "uid");
      verify(() => app.authUseCase.loginWithEmail(testEmail, testPassword, true)).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and stay on the login when the password is wrong', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.loginWithEmail(any(), any(), any()))
          .thenAnswer((_) async => left(UserNotFoundFailure("validations.invalid.user")));

      // Act
      await openLoginPage(tester);
      await fillCredentials(tester, password: "Errada@123");
      await tapVisible(tester, enterButton());

      // Assert
      expect(find.text(tr("validations.invalid.user")), findsOneWidget);
      expect(find.text(tr("pages.login.login.welcome")), findsOneWidget);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsNothing);
      expect(Session.user.id, isEmpty);

      await finishFlow(tester);
    } );

    testWidgets( 'should not call the login when the fields are invalid', ( tester ) async {
      // Act
      await openLoginPage(tester);
      await tapVisible(tester, enterButton());

      // Assert
      expect(find.text(tr("toast.error.invalid_fields_red_validations")), findsOneWidget);
      verifyNever(() => app.authUseCase.loginWithEmail(any(), any(), any()));

      await finishFlow(tester);
    } );

    testWidgets( 'should fill only the remembered e-mail when "remember me" was saved', ( tester ) async {
      // Arrange
      await app.setUp(storage: { "remember_login": "true", "login_email": "saved@example.com" });

      // Act
      await openLoginPage(tester);

      // Assert
      final emailField = tester.widget<TextFormField>(find.byType(TextFormField).at(0));
      final passwordField = tester.widget<TextFormField>(find.byType(TextFormField).at(1));
      expect(emailField.controller?.text, "saved@example.com");
      expect(passwordField.controller?.text, isEmpty);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await finishFlow(tester);
    } );

    testWidgets( 'should send rememberMe false when the user unchecks "remember me"', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.loginWithEmail(any(), any(), any())).thenAnswer((_) async => right(buildUser()));

      // Act
      await openLoginPage(tester);
      await tapVisible(tester, find.byType(Checkbox));
      await fillCredentials(tester);
      await tapVisible(tester, enterButton());

      // Assert
      verify(() => app.authUseCase.loginWithEmail(testEmail, testPassword, false)).called(1);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should start unchecked when "remember me" was disabled before', ( tester ) async {
      // Arrange
      await app.setUp(storage: { "remember_login": "false" });

      // Act
      await openLoginPage(tester);

      // Assert
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(0)).controller?.text, isEmpty);

      await finishFlow(tester);
    } );

    testWidgets( 'should skip the login and open the dashboard when the session is restored', ( tester ) async {
      // Arrange
      app.signIn(buildUser());

      // Act
      await pumpIthringVestApp(tester);

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      verifyNever(() => app.authUseCase.loginWithEmail(any(), any(), any()));

      await finishFlow(tester);
    } );

    testWidgets( 'should redirect to the register when the logged user has not finished it', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.loginWithEmail(any(), any(), any()))
          .thenAnswer((_) async => right(buildUser(stepMissing: "accounts", isRegisterFinished: false)));

      // Act
      await openLoginPage(tester);
      await fillCredentials(tester);
      await tapVisible(tester, enterButton());

      // Assert
      expect(find.text(tr("pages.login.register_account.welcome")), findsOneWidget);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsNothing);

      await finishFlow(tester);
    } );
  } );
}
