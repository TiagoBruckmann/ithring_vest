import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';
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
    app
      ..signIn(buildUser())
      ..accounts = [
        buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true),
        buildAccount(id: "savings", name: "Nubank", amount: 50000, typeAccount: "default_type_account.savings"),
        buildAccount(id: "usd", name: "Wise", amount: 10000, coin: usd),
      ];
  } );

  tearDown( () => app.dispose() );

  Finder hideValuesButton() => find.byTooltip(tr("pages.dashboard.hide_values"));

  group( 'Dashboard flow', () {
    testWidgets( 'should load the patrimony per currency and the main account', ( tester ) async {
      // Act
      await pumpIthringVestApp(tester);

      // Assert
      // Without quotation, BRL accounts are summed and USD is shown apart (product-context 3).
      expect(find.text(formatCoin(200000)), findsOneWidget);
      expect(find.text("USD: ${formatCoin(10000, coin: usd)}"), findsOneWidget);
      expect(find.text(formatCoin(150000)), findsOneWidget);
      expect(find.text(tr("pages.financial_score.title")), findsOneWidget);
      verify(app.accountUseCase.getUserAccounts).called(1);
      verify(app.categoryUseCase.getUserCategories).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should hide and show the values when the eye button is tapped', ( tester ) async {
      // Arrange
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, hideValuesButton());

      // Assert
      expect(find.text(formatCoin(200000)), findsNothing);
      expect(find.text(formatCoin(150000)), findsNothing);
      expect(find.text("USD: ••••••"), findsOneWidget);
      expect(find.text("••••••"), findsWidgets);

      // Act
      await tapVisible(tester, find.byTooltip(tr("pages.dashboard.show_values")));

      // Assert
      expect(find.text(formatCoin(200000)), findsOneWidget);
      expect(hideValuesButton(), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should clear the user data and go to the presentation when the logout is confirmed', ( tester ) async {
      // Arrange
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.byTooltip(tr("modal.logout.title")));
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

    testWidgets( 'should keep the dashboard when the logout is canceled', ( tester ) async {
      // Arrange
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.byTooltip(tr("modal.logout.title")));
      await tapVisible(tester, find.text(tr("shared.btn_cancel")));

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      verifyNever(app.authUseCase.logout);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and keep the session when the logout fails', ( tester ) async {
      // Arrange
      when(app.authUseCase.logout).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.byTooltip(tr("modal.logout.title")));
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.text(tr("toast.error.general")), findsOneWidget);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      expect(Session.user.id, "uid");

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and zero values when the accounts cannot be loaded', ( tester ) async {
      // Arrange
      when(app.accountUseCase.getUserAccounts).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await pumpIthringVestApp(tester, settle: false);

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(find.text(formatCoin(200000)), findsNothing);
      expect(find.text(formatCoin(0)), findsWidgets);
      // The score waits for accounts and categories: it is never calculated with partial data.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(app.accountMobx.isLoaded, isFalse);

      await finishFlow(tester);
    } );
  } );
}
