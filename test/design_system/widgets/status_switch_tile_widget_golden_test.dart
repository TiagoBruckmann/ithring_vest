@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/status_switch_tile_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  Widget tiles() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [

        for ( final isActive in [true, false] )
          StatusSwitchTileWidget(
            isActive: isActive,
            activeTitle: 'pages.wallet.accounts.active_account_title',
            activeSubtitle: 'pages.wallet.accounts.active_account_subtitle',
            inactiveTitle: 'pages.wallet.accounts.inactive_account_title',
            inactiveSubtitle: 'pages.wallet.accounts.inactive_account_subtitle',
            onChanged: ( _ ) {},
          ),

      ],
    );
  }

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'StatusSwitchTileWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( tiles() ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/status_switch_tile_widget_${entry.key}.png' ) );
    } );
  }
}
