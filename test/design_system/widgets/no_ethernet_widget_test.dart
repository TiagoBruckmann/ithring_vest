import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/no_ethernet_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  group( 'NoEthernetWidget', () {
    testWidgets( 'should render the wifi icon and the connection texts', ( tester ) async {
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      await timers.run( () => pumpApp( tester, const NoEthernetWidget() ) );

      // Assert
      expect( find.byIcon( Icons.wifi ), findsOneWidget );
      expect( find.byType( Text ), findsNWidgets( 2 ) );
      timers.cancelAll();
    } );

    testWidgets(
      'should translate the connection title and subheading',
      ( tester ) async {
        final timers = PeriodicTimerTracker();
        addTearDown( timers.cancelAll );

        // Arrange
        await timers.run( () => pumpApp( tester, const NoEthernetWidget() ) );

        // Assert
        expect( find.text( 'pages.connection.title' ), findsNothing );
        expect( find.text( 'pages.connection.subheading' ), findsNothing );
        timers.cancelAll();
      },
    );

    testWidgets( 'should fade out and then toggle the icon every 3 seconds', ( tester ) async {
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      await timers.run( () => pumpApp( tester, const NoEthernetWidget() ) );
      double opacity() => tester.widget<AnimatedOpacity>( find.byType( AnimatedOpacity ) ).opacity;

      // Act: first tick fades out
      await timers.run( () => tester.pump( const Duration( seconds: 3 ) ) );

      // Assert
      expect( opacity(), 0 );
      expect( find.byIcon( Icons.wifi ), findsOneWidget );

      // Act: second tick toggles the icon and fades in
      await timers.run( () => tester.pump( const Duration( seconds: 3 ) ) );

      // Assert
      expect( opacity(), 1 );
      expect( find.byIcon( Icons.wifi_off ), findsOneWidget );
      timers.cancelAll();
      await tester.pumpAndSettle();
    } );

    testWidgets(
      'should not leave a periodic timer running after being disposed',
      ( tester ) async {
        // Arrange
        await pumpApp( tester, const NoEthernetWidget() );

        // Act
        await tester.pumpWidget( const SizedBox.shrink() );

        // Assert: the binding fails the test when a periodic timer is still pending.
      },
    );
  } );
}
