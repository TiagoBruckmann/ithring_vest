@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'RegisterHeaderWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const RegisterHeaderWidget( step: 3, title: 'pages.login.register_account.welcome', subtitle: 'pages.login.register_account.subtitle' ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/register_header_widget_${entry.key}.png' ) );
    } );
  }
}
