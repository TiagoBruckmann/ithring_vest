@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/modules/financial_health/app/financial_health_page.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_highlights_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_detail_sheet.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/recommendations_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;
  late MockFinancialHealthMobx healthMobx;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    healthMobx = MockFinancialHealthMobx();
    await getIt.unregister<FinancialHealthMobx>();
    await getIt.unregister<UserMobx>();
    getIt
      ..registerSingleton<FinancialHealthMobx>(healthMobx)
      ..registerSingleton<UserMobx>(MockUserMobx());
    when(() => healthMobx.loadResult).thenReturn(null);
    when(() => healthMobx.evaluation).thenReturn(buildFullEvaluation());
    when(() => healthMobx.progress).thenReturn([
      buildHealthRecord("2026-08", evaluation: buildEvaluation(score: 45)),
      buildHealthRecord("2026-09", evaluation: buildEvaluation(score: null)),
      buildHealthRecord("2026-10", evaluation: buildEvaluation(score: 55)),
      buildHealthRecord("2026-11", evaluation: buildFullEvaluation()),
    ]);
  } );

  tearDown( () async => env.tearDown() );

  PillarResultEntity pillarOf( FinancialHealthPillarEnum pillar ) {
    return buildFullEvaluation().pillars.firstWhere(( item ) => item.pillar == pillar);
  }

  for ( final mode in goldenModes ) {
    testWidgets( 'FinancialHealthPage golden with the evaluation (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialHealthPage(), themeMode: mode);

      await expectGolden(tester, "financial_health_page", mode);
    } );

    testWidgets( 'FinancialHealthPage golden scrolled to the highlights and the progress (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialHealthPage(), themeMode: mode);
      await tester.scrollUntilVisible(find.byType(HealthHighlightsWidget), 300);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();

      await expectGolden(tester, "financial_health_page_bottom", mode);
    } );

    testWidgets( 'PillarDetailSheet golden of the security pillar (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialHealthPage(), themeMode: mode);
      final context = tester.element(find.byType(FinancialHealthPage));
      PillarDetailSheet.show(context, pillar: pillarOf(FinancialHealthPillarEnum.security), onManageGoals: () {}).ignore();
      await tester.pumpAndSettle();

      await expectGolden(tester, "pillar_detail_sheet", mode);
    } );

    testWidgets( 'PillarDetailSheet golden of the planning pillar (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialHealthPage(), themeMode: mode);
      final context = tester.element(find.byType(FinancialHealthPage));
      PillarDetailSheet.show(context, pillar: pillarOf(FinancialHealthPillarEnum.planning), onManageGoals: () {}).ignore();
      await tester.pumpAndSettle();

      await expectGolden(tester, "pillar_detail_sheet_planning", mode);
    } );

    testWidgets( 'RecommendationsSheet golden (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialHealthPage(), themeMode: mode);
      final context = tester.element(find.byType(FinancialHealthPage));
      RecommendationsSheet.show(context, recommendations: const ["build_reserve", "first_contributions", "review_distribution"]).ignore();
      await tester.pumpAndSettle();

      await expectGolden(tester, "recommendations_sheet", mode);
    } );
  }
}
