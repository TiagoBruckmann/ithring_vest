@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_card_widget.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'StrategyCardWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(StrategyCardWidget(distribution: buildDistribution("2026-11"), user: buildUser(), onEdit: () {})),
        themeMode: mode,
      );

      await expectGolden(tester, "strategy_card", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
