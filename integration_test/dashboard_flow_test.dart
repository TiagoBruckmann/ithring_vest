import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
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
