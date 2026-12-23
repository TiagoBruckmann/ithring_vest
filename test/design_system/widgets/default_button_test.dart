import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group( 'DefaultButton', () {
    testWidgets( 'should render the translated text', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: DefaultButton( function: () {}, text: 'shared.btn_continue' ) ) );

      // Assert
      expect( find.byType( ElevatedButton ), findsOneWidget );
      expect( find.text( 'shared.btn_continue' ), findsNothing );
    } );

    testWidgets( 'should call the function when tapped', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp( tester, Scaffold( body: DefaultButton( function: () => taps++, text: 'shared.btn_continue' ) ) );

      // Act
      await tester.tap( find.byType( ElevatedButton ) );

      // Assert
      expect( taps, 1 );
    } );
  } );
}
