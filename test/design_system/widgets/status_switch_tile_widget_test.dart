import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/status_switch_tile_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  late List<bool> changes;

  setUp( () {
    changes = [];
  } );

  Future<ThemeData> pumpTile( WidgetTester tester, { required bool isActive } ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: StatusSwitchTileWidget(
          isActive: isActive,
          activeTitle: 'pages.wallet.accounts.active_account_title',
          activeSubtitle: 'pages.wallet.accounts.active_account_subtitle',
          inactiveTitle: 'pages.wallet.accounts.inactive_account_title',
          inactiveSubtitle: 'pages.wallet.accounts.inactive_account_subtitle',
          onChanged: changes.add,
        ),
      ),
    );
    return Theme.of( tester.element( find.byType( StatusSwitchTileWidget ) ) );
  }

  group( 'StatusSwitchTileWidget', () {
    testWidgets( 'should show the active texts, icon and color', ( tester ) async {
      // Arrange / Act
      final theme = await pumpTile( tester, isActive: true );

      // Assert
      expect( find.text( 'Conta ativa' ), findsOneWidget );
      expect( find.textContaining( 'aparece na carteira' ), findsOneWidget );
      expect( tester.widget<Icon>( find.byIcon( Icons.check_circle ) ).color, theme.primaryColor );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isTrue );
    } );

    testWidgets( 'should show the inactive texts, icon and error color', ( tester ) async {
      // Arrange / Act
      final theme = await pumpTile( tester, isActive: false );

      // Assert
      expect( find.text( 'Conta inativa' ), findsOneWidget );
      expect( find.textContaining( 'fica fora do seu patrimônio' ), findsOneWidget );
      expect( tester.widget<Icon>( find.byIcon( Icons.lock_open_outlined ) ).color, theme.colorScheme.error );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isFalse );
    } );

    testWidgets( 'should inform the new value when the switch is tapped', ( tester ) async {
      // Arrange
      await pumpTile( tester, isActive: true );

      // Act
      await tester.tap( find.byType( Switch ) );
      await tester.pumpAndSettle();

      // Assert
      expect( changes, [false] );
    } );
  } );
}
