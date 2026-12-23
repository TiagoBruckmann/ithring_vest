@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  const openKey = Key( 'open_dialog' );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'showDefaultDialog should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        Scaffold(
          body: Center(
            child: ElevatedButton(
              key: openKey,
              onPressed: () => showCustomDialog(
                showDefaultDialog( title: 'modal.exit_app.title', body: const Text( 'Lorem ipsum dolor sit amet.' ) ),
              ),
              child: const Text( 'open' ),
            ),
          ),
        ),
        themeMode: entry.value,
      );

      // Act
      await tester.tap( find.byKey( openKey ) );
      await tester.pumpAndSettle();

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/dialog_widget_${entry.key}.png' ) );
    } );
  }
}
