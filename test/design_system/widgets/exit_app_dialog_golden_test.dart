@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  const openKey = Key( 'open_exit_dialog' );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'showExitAppDialog should match the ${entry.key} golden', ( tester ) async {
      // Arrange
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
        themeMode: entry.value,
      );

      // Act
      await tester.tap( find.byKey( openKey ) );
      await tester.pumpAndSettle();

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/exit_app_dialog_${entry.key}.png' ) );
    } );
  }
}
