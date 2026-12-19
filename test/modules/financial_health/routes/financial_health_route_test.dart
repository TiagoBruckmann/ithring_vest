import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/financial_health_path.dart';
import 'package:ithring_vest/modules/financial_health/app/financial_health_page.dart';
import 'package:ithring_vest/modules/financial_health/routes/financial_health_route.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  group( 'FinancialHealthPath', () {
    test( 'should expose the financial health path', () {
      expect(FinancialHealthPath().financialHealth, "/financial-health");
      expect(identical(FinancialHealthPath(), FinancialHealthPath()), isTrue);
    } );
  } );

  group( 'FinancialHealthRoute', () {
    test( 'should be a singleton with the financial health route', () {
      expect(identical(FinancialHealthRoute.getInstance(), FinancialHealthRoute.getInstance()), isTrue);
      expect(FinancialHealthRoute.getInstance().routes, hasLength(1));
    } );

    testWidgets( 'should build the FinancialHealthPage for the financial health path', ( tester ) async {
      // Arrange
      // The real store (empty data): the screen opens with the evaluation of the loaded data.
      await env.userMobx.loadUserData();

      // Act
      await pumpRouterApp(tester, routes: FinancialHealthRoute.getInstance().routes, initialLocation: FinancialHealthPath().financialHealth);

      // Assert
      expect(find.byType(FinancialHealthPage), findsOneWidget);
    } );
  } );
}
