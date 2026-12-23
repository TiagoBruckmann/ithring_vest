import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/import_note_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpCard( WidgetTester tester, { double textScale = 1, Size screenSize = testScreenSize } ) {
    return pumpApp(
      tester,
      // Built at runtime (not const) so the constructor is covered.
      Scaffold(body: SingleChildScrollView(child: ImportNoteCardWidget(key: UniqueKey()))),
      routes: [ReleasesPath().importBrokerageNote],
      textScale: textScale,
      screenSize: screenSize,
    );
  }

  group( 'ImportNoteCardWidget', () {
    testWidgets( 'should open the import of brokerage notes when tapped', ( tester ) async {
      // Arrange
      await pumpCard(tester);

      // Act
      await tester.tap(find.text("Importar nota de corretagem"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(ReleasesPath().importBrokerageNote)), findsOneWidget);
    } );

    testWidgets( 'should fit a small screen with an enlarged font', ( tester ) async {
      // Act
      await pumpCard(tester, textScale: 2, screenSize: const Size( 320, 640 ));

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text("Importar nota de corretagem"), findsOneWidget);
    } );
  } );
}
