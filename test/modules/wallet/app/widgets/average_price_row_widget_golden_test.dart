@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/average_price_row_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'AveragePriceRowWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          SizedBox(
            width: 214,
            child: AveragePriceRowWidget(
              asset: sampleAccount(amount: 100050, isInvestmentAccount: true, qtdStock: 3, hasQtdStock: true),
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "average_price_row_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
