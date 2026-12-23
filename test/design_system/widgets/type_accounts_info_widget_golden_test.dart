@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/type_accounts_info_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'TypeAccountsInfoWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const TypeAccountsInfoWidget( percentageColor: Colors.green, percentage: 4500, text: 'R\$ 1.000,00', optionalText: 'default_type_account.checking_account' ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/type_accounts_info_widget_${entry.key}.png' ) );
    } );
  }
}
