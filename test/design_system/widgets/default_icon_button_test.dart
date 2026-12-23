import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group( 'DefaultIconButton', () {
    testWidgets( 'should render the add icon and the translated text', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: DefaultIconButton( function: () {}, text: 'shared.btn_continue' ) ) );

      // Assert
      expect( find.byIcon( Icons.add ), findsOneWidget );
      expect( find.text( 'shared.btn_continue' ), findsNothing );
    } );

    testWidgets( 'should call the function when tapped', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp( tester, Scaffold( body: DefaultIconButton( function: () => taps++, text: 'shared.btn_continue' ) ) );

      // Act
      await tester.tap( find.byIcon( Icons.add ) );

      // Assert
      expect( taps, 1 );
    } );
  } );
}
