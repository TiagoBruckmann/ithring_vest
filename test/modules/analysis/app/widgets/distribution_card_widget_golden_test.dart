@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/distribution_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpCard( WidgetTester tester, SpendingDistribution distribution, ThemeMode mode ) {
    return pumpApp(
      tester,
      goldenBox(DistributionCardWidget(
        distribution: distribution,
        user: buildUser(),
        monthKeys: const ["2026-10", "2026-11"],
        selectedMonthKey: distribution.summary.monthKey,
        currentMonthKey: "2026-11",
        onMonthSelected: ( _ ) {},
      )),
      themeMode: mode,
    );
  }

  for ( final mode in goldenModes ) {
    testWidgets( 'DistributionCardWidget golden with the groups (${mode.name})', ( tester ) async {
      await pumpCard(tester, buildDistribution("2026-11", investments: 150000), mode);

      await expectGolden(tester, "distribution_card", mode, finder: find.byKey(goldenBoxKey));
    } );

    testWidgets( 'DistributionCardWidget golden without releases (${mode.name})', ( tester ) async {
      await pumpCard(tester, buildDistribution("2026-11", revenue: 0, essential: 0, nonEssential: 0), mode);

      await expectGolden(tester, "distribution_card_empty", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
