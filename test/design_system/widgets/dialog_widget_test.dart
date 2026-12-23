import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  const openKey = Key( 'open_dialog' );

  /// Pumps a page whose button opens the dialog built by [buildDialog].
  Future<void> pumpOpener( WidgetTester tester, Widget Function() buildDialog ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: Center(
          child: ElevatedButton(
            key: openKey,
            onPressed: () => showCustomDialog( buildDialog() ),
            child: const Text( 'open' ),
          ),
        ),
      ),
    );
    await tester.tap( find.byKey( openKey ) );
    await tester.pumpAndSettle();
  }

  group( 'showDefaultDialog', () {
    testWidgets( 'should show the title, the body and the default cancel/confirm actions', ( tester ) async {
      // Arrange / Act
      await pumpOpener( tester, () => showDefaultDialog( title: 'modal.exit_app.title', body: const Text( 'body' ) ) );

      // Assert
      expect( find.byType( AlertDialog ), findsOneWidget );
      expect( find.text( 'Deseja sair do app?' ), findsOneWidget );
      expect( find.text( 'body' ), findsOneWidget );
      expect( find.byType( TextButton ), findsNWidgets( 2 ) );
    } );

    testWidgets( 'should not be dismissed by tapping the barrier', ( tester ) async {
      // Arrange
      await pumpOpener( tester, () => showDefaultDialog( title: 'title', body: const Text( 'body' ) ) );

      // Act
      await tester.tapAt( const Offset( 5, 5 ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsOneWidget );
    } );

    testWidgets( 'should hide the actions when both texts are empty', ( tester ) async {
      // Arrange / Act
      await pumpOpener( tester, () => showDefaultDialog(
        title: 'title',
        body: const Text( 'body' ),
        textCancel: ' ',
        textConfirm: '',
        titleTextStyle: const TextStyle( fontSize: 30 ),
        horizontalPadding: 20,
      ) );

      // Assert
      expect( find.byType( TextButton ), findsNothing );
      expect( tester.widget<Text>( find.text( 'title' ) ).style?.fontSize, 30 );
    } );

    testWidgets( 'should keep the actions when only one text is empty', ( tester ) async {
      // Arrange / Act
      await pumpOpener( tester, () => showDefaultDialog( title: 'title', body: const Text( 'body' ), textCancel: '', textConfirm: 'ok' ) );

      // Assert
      expect( find.byType( TextButton ), findsNWidgets( 2 ) );
      expect( find.text( 'ok' ), findsOneWidget );
    } );

    testWidgets( 'should close the dialog when the close icon is tapped', ( tester ) async {
      // Arrange
      await pumpOpener( tester, () => showDefaultDialog( title: 'title', body: const Text( 'body' ) ) );

      // Act
      await tester.tap( find.byIcon( Icons.close ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsNothing );
    } );

    testWidgets( 'should close and call the cancel function when cancel is tapped', ( tester ) async {
      // Arrange
      var cancelCalls = 0;
      var confirmCalls = 0;
      await pumpOpener( tester, () => showDefaultDialog(
        title: 'title',
        body: const Text( 'body' ),
        textCancel: 'cancel',
        textConfirm: 'confirm',
        cancelTextColor: Colors.purple,
        cancelFunction: () => cancelCalls++,
        confirmFunction: () => confirmCalls++,
      ) );

      // Act
      await tester.tap( find.text( 'cancel' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsNothing );
      expect( cancelCalls, 1 );
      expect( confirmCalls, 0 );
    } );

    testWidgets( 'should close and call the confirm function when confirm is tapped', ( tester ) async {
      // Arrange
      var confirmCalls = 0;
      await pumpOpener( tester, () => showDefaultDialog(
        title: 'title',
        body: const Text( 'body' ),
        textCancel: 'cancel',
        textConfirm: 'confirm',
        confirmFunction: () => confirmCalls++,
      ) );

      // Act
      await tester.tap( find.text( 'confirm' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsNothing );
      expect( confirmCalls, 1 );
    } );

    testWidgets( 'should only close when cancel is tapped without a cancel function', ( tester ) async {
      // Arrange
      await pumpOpener( tester, () => showDefaultDialog( title: 'title', body: const Text( 'body' ), textCancel: 'cancel', textConfirm: 'confirm' ) );

      // Act
      await tester.tap( find.text( 'cancel' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsNothing );
    } );

    testWidgets( 'should only close when confirm is tapped without a confirm function', ( tester ) async {
      // Arrange
      await pumpOpener( tester, () => showDefaultDialog( title: 'title', body: const Text( 'body' ), textCancel: 'cancel', textConfirm: 'confirm' ) );

      // Act
      await tester.tap( find.text( 'confirm' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( AlertDialog ), findsNothing );
    } );
  } );

  group( 'showLoadingDialog', () {
    testWidgets( 'should show the message in a non dismissible dialog', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        Scaffold(
          body: Center(
            child: ElevatedButton(
              key: openKey,
              onPressed: () => showLoadingDialog( 'loading...' ),
              child: const Text( 'open' ),
            ),
          ),
        ),
      );

      // Act
      await tester.tap( find.byKey( openKey ) );
      await tester.pumpAndSettle();
      await tester.tapAt( const Offset( 5, 5 ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'loading...' ), findsOneWidget );
    } );
  } );
}
