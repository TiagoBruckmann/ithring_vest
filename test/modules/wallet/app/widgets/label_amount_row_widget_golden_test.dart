@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'LabelAmountRowWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          const SizedBox(
            width: 214,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LabelAmountRowWidget( label: 'Inter', amount: r'R$ 250,00' ),
                LabelAmountRowWidget( label: 'Conta de investimentos de longo prazo', amount: r'R$ 999.999.999.999,99' ),
              ],
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "label_amount_row_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
