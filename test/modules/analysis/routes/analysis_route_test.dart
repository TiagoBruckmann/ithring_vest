import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/modules/analysis/app/analysis_page.dart';
import 'package:ithring_vest/modules/analysis/app/financial_strategy_page.dart';
import 'package:ithring_vest/modules/analysis/routes/analysis_route.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  group( 'AnalysisPath', () {
    test( 'should expose the analysis paths', () {
      expect(AnalysisPath().analysis, "/analysis");
      expect(AnalysisPath().financialStrategy, "/financial-strategy");
      expect(identical(AnalysisPath(), AnalysisPath()), isTrue);
    } );
  } );

  group( 'AnalysisRoute', () {
    test( 'should be a singleton with the analysis and strategy routes', () {
      expect(identical(AnalysisRoute.getInstance(), AnalysisRoute.getInstance()), isTrue);
      expect(AnalysisRoute.getInstance().routes, hasLength(2));
    } );

    testWidgets( 'should build the AnalysisPage for the analysis path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: AnalysisRoute.getInstance().routes, initialLocation: AnalysisPath().analysis);

      // Assert
      expect(find.byType(AnalysisPage), findsOneWidget);
    } );

    testWidgets( 'should build the FinancialStrategyPage for the strategy path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: AnalysisRoute.getInstance().routes, initialLocation: AnalysisPath().financialStrategy);

      // Assert
      expect(find.byType(FinancialStrategyPage), findsOneWidget);
    } );
  } );
}
