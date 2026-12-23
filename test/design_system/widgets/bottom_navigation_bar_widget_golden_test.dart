@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'BottomNavigationBarWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const Align( alignment: Alignment.bottomCenter, child: BottomNavigationBarWidget( selectedIndex: 3 ) ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/bottom_navigation_bar_widget_${entry.key}.png' ) );
    } );
  }
}
