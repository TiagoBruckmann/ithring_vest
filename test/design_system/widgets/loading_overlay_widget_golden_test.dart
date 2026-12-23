@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'LoadingOverlayWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange: the indeterminate indicator never settles, so the child is inserted afterwards.
      await pumpAppDeferred(
        tester,
        goldenFrame(
          const LoadingOverlayWidget(
            isLoading: true,
            message: 'shared.btn_continue',
            child: Center( child: Text( 'Lorem ipsum dolor sit amet.' ) ),
          ),
        ),
        themeMode: entry.value,
      );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/loading_overlay_widget_${entry.key}.png' ) );
    } );
  }
}
