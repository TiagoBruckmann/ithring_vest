import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_route.dart';
import 'package:ithring_vest/modules/releases/app/releases_page.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
  } );

  tearDown( () async => env.tearDown() );

  Future<void> pumpDashboard( WidgetTester tester ) async {
    await pumpApp(
      tester,
      const DashboardPage(),
      routes: [AuthPath.loginPath.presentation],
    );
  }

  group( 'DashboardPage "see all"', () {
    Future<void> pumpWithReleasesRoute( WidgetTester tester ) async {
      await pumpRouterApp(
        tester,
        initialLocation: DashPath().dashboard,
        routes: [...DashRoute.getInstance().routes, ...ReleasesRoute.getInstance().routes],
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapSeeAll( WidgetTester tester ) async {
      await tester.ensureVisible(find.text("Ver todos"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ver todos"));
      await tester.pumpAndSettle();
    }

    testWidgets( 'should open the releases of the month with the values shown', ( tester ) async {
      // Arrange
      await pumpWithReleasesRoute(tester);

      // Act
      await tapSeeAll(tester);

      // Assert
      final page = tester.widget<ReleasesPage>(find.byType(ReleasesPage));
      expect(page.isHidden, isFalse);
      expect(find.byType(BackButton), findsOneWidget);
    } );

    testWidgets( 'should open the releases with the values hidden when they are hidden in the dashboard', ( tester ) async {
      // Arrange
      await pumpWithReleasesRoute(tester);
      await tester.tap(find.byTooltip("Ocultar valores"));
      await tester.pumpAndSettle();

      // Act
      await tapSeeAll(tester);

      // Assert
      expect(tester.widget<ReleasesPage>(find.byType(ReleasesPage)).isHidden, isTrue);
    } );
  } );

  group( 'DashboardPage', () {
    testWidgets( 'should load the user data and show the patrimony, main account and monthly flow', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(sampleUserCategories()));

      // Act
      await pumpDashboard(tester);

      // Assert
      verify(() => env.accountUseCase.getUserAccounts()).called(1);
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
      expect(find.textContaining("Murtagh!"), findsOneWidget);
      // BRL patrimony: 1.500,00 + 500,00 + 300,00 (USD accounts are shown apart, never summed).
      expect(find.text("R\$ 2.300,00"), findsOneWidget);
      expect(find.text("USD: \$ 2,200.49"), findsOneWidget);
      expect(find.text("R\$ 1.500,00"), findsOneWidget);
      expect(find.text("R\$ 8.000,00"), findsOneWidget);
      expect(find.text("R\$ 1.800,00"), findsOneWidget);
      expect(find.byType(FinancialScoreWidget), findsOneWidget);
    } );

    testWidgets( 'should show zero values when the user has no accounts nor categories', ( tester ) async {
      // Arrange / Act
      await pumpDashboard(tester);

      // Assert
      expect(find.text(Session.coinFormatter.intToCoin(0)), findsNWidgets(4));
      expect(find.textContaining("USD:"), findsNothing);
    } );

    testWidgets( 'should hide and show every value when the eye button is tapped', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
      await pumpDashboard(tester);

      // Act
      await tester.tap(find.byIcon(Icons.remove_red_eye_outlined));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("R\$ 2.300,00"), findsNothing);
      expect(find.text("USD: ••••••"), findsOneWidget);
      expect(find.text("••••••"), findsNWidgets(4));

      // Act
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("R\$ 2.300,00"), findsOneWidget);
    } );

    testWidgets( 'should show the error toast when the accounts cannot be loaded', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await pumpApp(tester, const TickerMode(enabled: false, child: DashboardPage()));
      await tester.pump();

      // Assert
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should reload the data with forceRefresh on pull to refresh', ( tester ) async {
      // Arrange
      await pumpDashboard(tester);

      // Act
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.accountUseCase.getUserAccounts()).called(2);
      verify(() => env.categoryUseCase.getUserCategories()).called(2);
    } );

    testWidgets( 'should logout and go to the presentation when the logout is confirmed', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.logout()).thenAnswer((_) async => right(null));
      await pumpDashboard(tester);

      // Act
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.authUseCase.logout()).called(1);
      expect(find.text(routePlaceholder(AuthPath.loginPath.presentation)), findsOneWidget);
      expect(env.userMobx.user.id, isEmpty);
    } );

    testWidgets( 'should keep the user on the dashboard and show the error when the logout fails', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.logout()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpDashboard(tester);

      // Act
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show a single patrimony in BRL and the quotation time when the USD rate is available', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
      when(() => env.quoteRepo.getExchangeRates(any())).thenAnswer((_) async => right([buildRate("USD", "BRL", "5")]));

      // Act
      await pumpDashboard(tester);

      // Assert
      // R$ 2.300,00 + USD 2,200.49 x 5 = R$ 13.302,45, without the USD total apart.
      expect(find.text("R\$ 13.302,45"), findsOneWidget);
      expect(find.textContaining("USD:"), findsNothing);
      expect(find.text("Cotação das 10:30"), findsOneWidget);
      expect(find.textContaining("Cotação indisponível"), findsNothing);
      // The main account keeps its own balance.
      expect(find.text("R\$ 1.500,00"), findsOneWidget);
    } );

    testWidgets( 'should show the other currencies apart and the unavailable notice without a rate', ( tester ) async {
      // Arrange
      // The ModulesTestEnv answers every quotation with UnauthorizedFailure (token without the module).
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));

      // Act
      await pumpDashboard(tester);

      // Assert
      expect(find.text("R\$ 2.300,00"), findsOneWidget);
      expect(find.text("USD: \$ 2,200.49"), findsOneWidget);
      expect(find.text("Cotação indisponível: outras moedas aparecem separadas"), findsOneWidget);
      verify(() => env.quoteRepo.getExchangeRates(any())).called(1);
    } );

    testWidgets( 'should not show any quotation status when everything is in the user currency', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(const AccountAggregator().buildHierarchy([sampleAccount(isDefault: true)])));

      // Act
      await pumpDashboard(tester);

      // Assert
      expect(find.textContaining("Cotação"), findsNothing);
      verifyZeroInteractions(env.quoteRepo);
    } );

    testWidgets( 'should ask to close the app when the back button is pressed', ( tester ) async {
      // Arrange
      await pumpDashboard(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(DashboardPage), findsOneWidget);
    } );
  } );
}
