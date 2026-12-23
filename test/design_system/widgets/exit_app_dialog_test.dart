import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  const openKey = Key( 'open_exit_dialog' );

  late List<MethodCall> platformCalls;

  setUp( () {
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      ( call ) async {
        platformCalls.add( call );
        return null;
      },
    );
  } );

  tearDown( () {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler( SystemChannels.platform, null );
  } );

  Future<void> openDialog( WidgetTester tester ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: Builder(
          builder: ( context ) => Center(
            child: ElevatedButton(
              key: openKey,
              onPressed: () => showExitAppDialog( context ),
              child: const Text( 'open' ),
            ),
          ),
        ),
      ),
    );
    await tester.tap( find.byKey( openKey ) );
    await tester.pumpAndSettle();
  }

  bool closedTheApp() => platformCalls.any( ( call ) => call.method == 'SystemNavigator.pop' );

  group( 'showExitAppDialog', () {
    testWidgets( 'should show the translated title and subtitle', ( tester ) async {
      // Arrange / Act
      await openDialog( tester );

      // Assert
      expect( find.text( 'Deseja sair do app?' ), findsOneWidget );
      expect( find.text( 'Você realmente deseja sair do app?' ), findsOneWidget );
    } );

    testWidgets( 'should close the app when confirm is tapped', ( tester ) async {
      // Arrange
      await openDialog( tester );

      // Act
      await tester.tap( find.byType( TextButton ).last );
      await tester.pumpAndSettle();

      // Assert
      expect( closedTheApp(), isTrue );
      expect( find.byType( AlertDialog ), findsNothing );
    } );

    testWidgets( 'should keep the app open when cancel is tapped', ( tester ) async {
      // Arrange
      await openDialog( tester );

      // Act
      await tester.tap( find.byType( TextButton ).first );
      await tester.pumpAndSettle();

      // Assert
      expect( closedTheApp(), isFalse );
      expect( find.byType( AlertDialog ), findsNothing );
    } );
  } );
}
