@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/no_ethernet_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'NoEthernetWidget should match the ${entry.key} golden', ( tester ) async {
      // The widget starts a periodic timer that is never cancelled (reported as a bug).
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      await timers.run( () => pumpApp( tester, const NoEthernetWidget(), themeMode: entry.value ) );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/no_ethernet_widget_${entry.key}.png' ) );
      timers.cancelAll();
    } );
  }
}
