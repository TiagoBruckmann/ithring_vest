import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/design_system/widgets/type_accounts_info_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  CircularProgressPainterWidget painter( WidgetTester tester ) {
    return tester.widget<CustomPaint>(
      find.byWidgetPredicate( ( widget ) => widget is CustomPaint && widget.painter is CircularProgressPainterWidget ),
    ).painter! as CircularProgressPainterWidget;
  }

  group( 'TypeAccountsInfoWidget', () {
    testWidgets( 'should show the percentage without decimals and the translated text', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const Scaffold(
          body: TypeAccountsInfoWidget( percentageColor: Colors.green, percentage: 4500, text: 'shared.btn_continue' ),
        ),
      );

      // Assert
      expect( find.textContaining( '45' ), findsOneWidget );
      expect( find.textContaining( '45,00' ), findsNothing );
      expect( find.text( 'shared.btn_continue' ), findsNothing );
      expect( tester.widget<Text>( find.textContaining( '%' ) ).style?.color, Colors.green );
      expect( painter( tester ).primaryColor, Colors.green );
    } );

    testWidgets(
      'should draw the same percentage that it shows in the text',
      ( tester ) async {
        // Arrange / Act
        await pumpApp(
          tester,
          const Scaffold(
            body: TypeAccountsInfoWidget( percentageColor: Colors.green, percentage: 4500, text: 'text' ),
          ),
        );

        // Assert: the text shows 45% (int x 100), so the arc must be 0.45 of the circle.
        expect( painter( tester ).progress, closeTo( 0.45, 0.0001 ) );
      },
    );

    testWidgets( 'should show the translated optional text above the raw text', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const Scaffold(
          body: TypeAccountsInfoWidget(
            percentageColor: Colors.red,
            percentage: 0,
            text: 'R\$ 10,00',
            optionalText: 'unknown.key',
          ),
        ),
      );

      // Assert
      expect( find.text( 'unknown.key\nR\$ 10,00' ), findsOneWidget );
      expect( painter( tester ).progress, 0 );
    } );
  } );
}
