import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/financial_health/app/financial_health_page.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_info_sheet.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_progress_chart_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_score_header_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_card_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_detail_sheet.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/recommendations_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;
  late MockFinancialHealthMobx healthMobx;
  late MockUserMobx userMobx;

  /// "Gerenciar objetivos" goes to the planning tab (`/categories?tab=goals`): the route matches the path.
  final planningPath = CategoriesPath().categories;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    healthMobx = MockFinancialHealthMobx();
    userMobx = MockUserMobx();
    await getIt.unregister<FinancialHealthMobx>();
    await getIt.unregister<UserMobx>();
    getIt
      ..registerSingleton<FinancialHealthMobx>(healthMobx)
      ..registerSingleton<UserMobx>(userMobx);
    when(() => healthMobx.loadResult).thenReturn(null);
    when(() => healthMobx.progress).thenReturn(const []);
    when(() => userMobx.loadUserData(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
  } );

  tearDown( () async => env.tearDown() );

  void stubEvaluation( FinancialHealthEvaluationEntity? evaluation, { List<FinancialHealthRecordEntity> progress = const [] } ) {
    when(() => healthMobx.evaluation).thenReturn(evaluation);
    when(() => healthMobx.progress).thenReturn(progress);
  }

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group( 'FinancialHealthPage', () {
    testWidgets( 'should show a loading indicator while the evaluation is not ready', ( tester ) async {
      // Arrange
      stubEvaluation(null);

      // Act
      await pumpAppDeferred(tester, const FinancialHealthPage());

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(HealthScoreHeaderWidget), findsNothing);
    } );

    testWidgets( 'should show the error and reload the user data on retry', ( tester ) async {
      // Arrange
      stubEvaluation(null);
      when(() => healthMobx.loadResult).thenReturn(const StoreFailure("toast.error.server"));
      await pumpApp(tester, const FinancialHealthPage());
      expect(find.text("Não foi possível carregar sua saúde financeira."), findsOneWidget);

      // Act
      await tester.tap(find.widgetWithText(FilledButton, "Tentar novamente"));
      await tester.pump();

      // Assert
      verify(() => userMobx.loadUserData(forceRefresh: true)).called(1);
    } );

    testWidgets( 'should show the score, the pillars, the tip, the highlights and the progress', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation(), progress: [
        buildHealthRecord("2026-10", evaluation: buildEvaluation(score: 55)),
        buildHealthRecord("2026-11", evaluation: buildFullEvaluation()),
      ]);

      // Act
      // Built at runtime (not const) so the constructor is covered.
      await pumpApp(tester, FinancialHealthPage(key: UniqueKey()));

      // Assert
      expect(find.text("Saúde Financeira"), findsOneWidget);
      expect(find.byType(HealthScoreHeaderWidget), findsOneWidget);
      expect(find.text("62"), findsOneWidget);
      expect(find.text("Seus pilares financeiros"), findsOneWidget);
      expect(find.byType(PillarCardWidget), findsNWidgets(5));
      await tester.scrollUntilVisible(find.text("Dica do IthringVest"), 200);
      expect(find.text("Comece a planejar seus primeiros aportes."), findsOneWidget);
      await tester.scrollUntilVisible(find.text("Pontos positivos"), 200);
      expect(find.text("Sua reserva de emergência está bem encaminhada."), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(HealthProgressChartWidget), 200);
      expect(find.text("Seu progresso"), findsOneWidget);
    } );

    testWidgets( 'should show two pillars per row on a wide screen', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());

      // Act
      await pumpApp(tester, const FinancialHealthPage(), screenSize: const Size(900, 1400));

      // Assert
      final security = tester.getRect(find.byType(PillarCardWidget).at(0));
      final control = tester.getRect(find.byType(PillarCardWidget).at(1));
      expect(security.top, control.top);
      expect(security.width, lessThan(450));
    } );

    testWidgets( 'should show one pillar per row with a large font', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());

      // Act
      await pumpApp(tester, const FinancialHealthPage(), screenSize: const Size(900, 1400), textScale: 1.5);

      // Assert
      final security = tester.getRect(find.byType(PillarCardWidget).at(0));
      final control = tester.getRect(find.byType(PillarCardWidget).at(1));
      expect(control.top, greaterThan(security.top));
    } );

    testWidgets( 'should reload the user data on pull-to-refresh', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());
      await pumpApp(tester, const FinancialHealthPage());

      // Act
      await tester.fling(find.byType(HealthScoreHeaderWidget), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      verify(() => userMobx.loadUserData(forceRefresh: true)).called(1);
    } );

    testWidgets( 'should open how the score is calculated from the app bar', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());
      await pumpApp(tester, const FinancialHealthPage());

      // Act
      await tester.tap(find.byTooltip("Como calculamos"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(HealthInfoSheet), findsOneWidget);
    } );

    testWidgets( 'should open the indicators of a pillar when it is tapped', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());
      await pumpApp(tester, const FinancialHealthPage());

      // Act
      await tapVisible(tester, find.text("Controle Financeiro"));

      // Assert
      expect(find.byType(PillarDetailSheet), findsOneWidget);
      expect(find.text("Gastos x receita"), findsOneWidget);
      expect(find.text("Gerenciar objetivos"), findsNothing);
    } );

    testWidgets( 'should open the goals from the planning pillar', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());
      await pumpApp(tester, const FinancialHealthPage(), routes: [planningPath]);
      await tapVisible(tester, find.text("Planejamento Financeiro"));

      // Act
      await tester.tap(find.text("Gerenciar objetivos"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PillarDetailSheet), findsNothing);
      expect(find.text(routePlaceholder(planningPath)), findsOneWidget);
    } );

    testWidgets( 'should open every recommendation from the tip', ( tester ) async {
      // Arrange
      stubEvaluation(buildFullEvaluation());
      await pumpApp(tester, const FinancialHealthPage());

      // Act
      await tapVisible(tester, find.widgetWithText(OutlinedButton, "Ver dicas"));

      // Assert
      expect(find.byType(RecommendationsSheet), findsOneWidget);
      expect(find.text("Dicas para você"), findsOneWidget);
      expect(find.text("Avalie a distribuição do seu patrimônio."), findsOneWidget);
    } );
  } );
}
