@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/modules/analysis/app/financial_strategy_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  /// Tall enough to show the whole page (model, sliders, preview and tip).
  const fullPageSize = Size( 390, 1400 );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'FinancialStrategyPage golden with the revenue of the month (${mode.name})', ( tester ) async {
      // R$ 3.500,00 of revenue, as in the mockup.
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right([
        buildCategory(isRevenue: true, valueLimit: 350000, valueSpent: 350000),
      ]));
      await tester.runAsync(() => env.categoryMobx.getCategories());
      await pumpApp(tester, const FinancialStrategyPage(), themeMode: mode, screenSize: fullPageSize);

      await expectGolden(tester, "financial_strategy_page", mode);
    } );

    testWidgets( 'FinancialStrategyPage golden without revenue and above 100% (${mode.name})', ( tester ) async {
      await pumpApp(tester, const FinancialStrategyPage(), themeMode: mode, screenSize: fullPageSize);
      tester.widget<Slider>(find.byType(Slider).first).onChanged?.call(65);
      await tester.pumpAndSettle();

      await expectGolden(tester, "financial_strategy_page_invalid", mode);
    } );
  }
}
