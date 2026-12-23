import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  group( 'LoadingOverlayWidget', () {
    testWidgets( 'should only show the child when it is not loading', ( tester ) async {
      // Arrange / Act
      await pumpApp( tester, const LoadingOverlayWidget( child: Text( 'content' ) ) );

      // Assert
      expect( find.text( 'content' ), findsOneWidget );
      expect( find.byType( CircularProgressIndicator ), findsNothing );
    } );

    testWidgets( 'should cover the child with a progress indicator and the translated message when loading', ( tester ) async {
      // Arrange / Act
      await pumpAppDeferred(
        tester,
        const Scaffold(
          body: LoadingOverlayWidget( isLoading: true, message: 'shared.btn_continue', child: Text( 'content' ) ),
        ),
      );

      // Assert
      expect( find.text( 'content' ), findsOneWidget );
      expect( find.byType( CircularProgressIndicator ), findsOneWidget );
      expect( find.text( 'shared.btn_continue' ), findsNothing );
      expect( find.byType( Text ), findsNWidgets( 2 ) );
    } );
  } );
}
