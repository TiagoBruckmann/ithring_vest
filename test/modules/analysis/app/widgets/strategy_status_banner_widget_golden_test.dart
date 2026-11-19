@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_status_banner_widget.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  const statuses = <String, StrategyStatus>{
    "no_revenue": StrategyNoRevenue(),
    "over_essential": StrategyOverEssential(1200),
    "over_non_essential": StrategyOverNonEssential(500),
    "within": StrategyWithin(500),
  };

  for ( final mode in goldenModes ) {
    for ( final MapEntry(:key, :value) in statuses.entries ) {
      testWidgets( 'StrategyStatusBannerWidget golden $key (${mode.name})', ( tester ) async {
        await pumpApp(tester, goldenBox(StrategyStatusBannerWidget(status: value)), themeMode: mode);

        await expectGolden(tester, "strategy_status_banner_$key", mode, finder: find.byKey(goldenBoxKey));
      } );
    }
  }
}
