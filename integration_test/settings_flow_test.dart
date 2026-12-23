import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll( () async {
    await setUpFlowEnvironment();
    registerFallbackValue(brl);
  } );

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app
      ..signIn(buildUser())
      ..accounts = [
        buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true),
        buildAccount(id: "usd", name: "Wise", amount: 10000, coin: usd),
      ];
    when(() => app.userUseCase.updateMainCoin(any(), any())).thenAnswer((invocation) async {
      final user = invocation.positionalArguments.first as UserEntity;
      return right(user.copyWith(coin: invocation.positionalArguments.last as CoinEntity));
    });
  } );

  tearDown( () => app.dispose() );

  /// The user's name in the dashboard AppBar opens the settings.
  Future<void> openSettings( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.textContaining("Murtagh Morzansson!", findRichText: true));
    expect(find.text(tr("pages.settings.title")), findsOneWidget);
  }

  group( 'Settings flow', () {
    testWidgets( 'should open the settings from the user name with the preferences first', ( tester ) async {
      // Act
      await openSettings(tester);

      // Assert
      expect(find.text(tr("pages.settings.preferences.title")), findsOneWidget);
      expect(find.text("BRL · R\$"), findsOneWidget);
      expect(find.text("murtagh@example.com"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should change the main currency and convert the patrimony to it', ( tester ) async {
      // Arrange
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.preferences.main_coin")));
      await tapVisible(tester, find.text(tr("coins.USD")));
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      verify(() => app.userUseCase.updateMainCoin(any(), usd)).called(1);
      expect(Session.user.coinAcronym, "USD");
      expect(find.text("USD · \$"), findsOneWidget);
      expect(find.text(tr("toast.success.main_coin_updated")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should open the release notes shipped with the app from "Novidades"', ( tester ) async {
      // Arrange
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.about.news")));

      // Assert
      expect(find.text(tr("pages.release_notes.subtitle")), findsOneWidget);
      expect(find.text(tr("pages.release_notes.version", params: { "version": "1.0.0" })), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should clear the user data and go to the presentation when the logout is confirmed', ( tester ) async {
      // Arrange
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.logout.title")));
      expect(find.text(tr("modal.logout.subtitle")), findsOneWidget);
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.text(tr("pages.login.presentation.have_account")), findsOneWidget);
      expect(Session.user.id, isEmpty);
      expect(app.accountMobx.accountList, isEmpty);
      expect(app.accountMobx.isLoaded, isFalse);
      expect(app.categoryMobx.isLoaded, isFalse);
      verify(app.authUseCase.logout).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the settings when the logout is canceled', ( tester ) async {
      // Arrange
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.logout.title")));
      await tapVisible(tester, find.text(tr("shared.btn_cancel")));

      // Assert
      expect(find.text(tr("pages.settings.title")), findsOneWidget);
      verifyNever(app.authUseCase.logout);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and keep the session when the logout fails', ( tester ) async {
      // Arrange
      when(app.authUseCase.logout).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.logout.title")));
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.text(tr("toast.error.general")), findsOneWidget);
      expect(find.text(tr("pages.settings.title")), findsOneWidget);
      expect(Session.user.id, "uid");

      await finishFlow(tester);
    } );

    testWidgets( 'should delete the account with the password and go to the presentation', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.deleteAccount(any())).thenAnswer((_) async => right(null));
      await openSettings(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.settings.delete_account.title")));
      await tester.enterText(find.byType(TextField), "Senha@123");
      await tapVisible(tester, find.widgetWithText(TextButton, tr("pages.settings.delete_account.confirm")));

      // Assert
      verify(() => app.authUseCase.deleteAccount("Senha@123")).called(1);
      expect(find.text(tr("pages.login.presentation.have_account")), findsOneWidget);
      expect(Session.user.id, isEmpty);

      await finishFlow(tester);
    } );
  } );
}
