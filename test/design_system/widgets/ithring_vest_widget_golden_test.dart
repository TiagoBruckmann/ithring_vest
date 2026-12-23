@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/ithring_vest_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'IthringVestWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const Center( child: IthringVestWidget() ) ), themeMode: entry.value );

      // Asset images are decoded outside the fake async zone.
      final image = tester.widget<Image>( find.byType( Image ) ).image;
      await tester.runAsync( () => precacheImage( image, tester.element( find.byType( IthringVestWidget ) ) ) );
      await tester.pumpAndSettle();

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/ithring_vest_widget_${entry.key}.png' ) );
    } );
  }
}
