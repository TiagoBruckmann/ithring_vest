import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  CircularProgressPainterWidget buildPainter( double progress ) {
    return CircularProgressPainterWidget(
      progress: progress,
      primaryColor: Colors.green,
      backgroundColor: Colors.grey,
    );
  }

  group( 'CircularProgressPainterWidget', () {
    test( 'should always repaint', () {
      // Arrange
      final painter = buildPainter( 0.5 );

      // Act
      final shouldRepaint = painter.shouldRepaint( buildPainter( 0.5 ) );

      // Assert
      expect( shouldRepaint, isTrue );
    } );

    for ( final progress in [0.0, 0.5, 1.0] ) {
      test( 'should paint without errors when progress is $progress', () {
        // Arrange
        final recorder = PictureRecorder();
        final canvas = Canvas( recorder );

        // Act
        buildPainter( progress ).paint( canvas, const Size( 110, 110 ) );
        final picture = recorder.endRecording();

        // Assert
        expect( picture, isNotNull );
        picture.dispose();
      } );
    }
  } );
}
