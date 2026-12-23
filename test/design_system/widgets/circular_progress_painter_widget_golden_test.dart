@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'CircularProgressPainterWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( Center( child: SizedBox( width: 110, height: 110, child: CustomPaint( painter: CircularProgressPainterWidget( progress: 0.65, primaryColor: Colors.green, backgroundColor: Colors.grey ) ) ) ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/circular_progress_painter_widget_${entry.key}.png' ) );
    } );
  }
}
