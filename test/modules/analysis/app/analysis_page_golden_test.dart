@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/analysis/app/analysis_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  /// Tall enough to show the whole page (score, distribution, status, strategy and evolution).
  const fullPageSize = Size( 390, 1900 );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right([
      buildCategory(isRevenue: true, valueLimit: 1000000, valueSpent: 1000000),
      buildCategory(isEssentialExpense: true, valueSpent: 450000),
      buildCategory(valueSpent: 200000),
    ]));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'AnalysisPage golden with the current month (${mode.name})', ( tester ) async {
      when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(sampleAnalysisPastMonths()));
      await pumpApp(tester, const AnalysisPage(), themeMode: mode, screenSize: fullPageSize);

      await expectGolden(tester, "analysis_page", mode);
    } );

    testWidgets( 'AnalysisPage golden without the investments (${mode.name})', ( tester ) async {
      when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(sampleAnalysisPastMonths()));
      when(env.analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpApp(tester, const AnalysisPage(), themeMode: mode, screenSize: fullPageSize);

      await expectGolden(tester, "analysis_page_investments_missing", mode);
    } );

    testWidgets( 'AnalysisPage golden without releases (${mode.name})', ( tester ) async {
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(const []));
      when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(<MonthlySummaryEntity>[]));
      await pumpApp(tester, const AnalysisPage(), themeMode: mode, screenSize: fullPageSize);

      await expectGolden(tester, "analysis_page_empty", mode);
    } );

    testWidgets( 'AnalysisPage golden with the load error (${mode.name})', ( tester ) async {
      when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym")))
        .thenAnswer((_) async => left<Failure, List<MonthlySummaryEntity>>(ServerFailure("toast.error.server")));
      await pumpApp(tester, const AnalysisPage(), themeMode: mode);

      await expectGolden(tester, "analysis_page_error", mode);
    } );
  }
}
