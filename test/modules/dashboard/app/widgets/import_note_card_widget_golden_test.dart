@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/import_note_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'ImportNoteCardWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        // The column gives the card its own height, like the scrollable dashboard.
        goldenBox(const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 358, child: ImportNoteCardWidget()),
          ],
        )),
        themeMode: mode,
      );

      await expectGolden(tester, "import_note_card_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
