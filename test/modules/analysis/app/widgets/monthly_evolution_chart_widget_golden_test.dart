@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/monthly_evolution_chart_widget.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'MonthlyEvolutionChartWidget golden with a gap and a month above the revenue (${mode.name})', ( tester ) async {
      final months = [
        buildDistribution("2026-06", revenue: 800000, essential: 400000, nonEssential: 200000),
        buildDistribution("2026-07", revenue: 0, essential: 100000, nonEssential: 0),
        buildDistribution("2026-08", revenue: 900000, nonEssential: 300000),
        buildDistribution("2026-09", revenue: 100000, essential: 120000, nonEssential: 10000),
        buildDistribution("2026-10", essential: 620000, nonEssential: 300000),
        buildDistribution("2026-11"),
      ];
      await pumpApp(tester, goldenBox(MonthlyEvolutionChartWidget(months: months)), themeMode: mode);

      await expectGolden(tester, "monthly_evolution_chart", mode, finder: find.byKey(goldenBoxKey));
    } );

    testWidgets( 'MonthlyEvolutionChartWidget golden without revenue (${mode.name})', ( tester ) async {
      await pumpApp(tester, goldenBox(MonthlyEvolutionChartWidget(months: [buildDistribution("2026-11", revenue: 0)])), themeMode: mode);

      await expectGolden(tester, "monthly_evolution_chart_empty", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
