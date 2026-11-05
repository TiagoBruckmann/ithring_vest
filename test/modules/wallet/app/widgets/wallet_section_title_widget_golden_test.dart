@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/wallet_section_title_widget.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'WalletSectionTitleWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          const WalletSectionTitleWidget(
            title: "pages.wallet.credit_card.title",
            featureName: "pages.wallet.credit_card.cards",
            qtdItems: 2,
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "wallet_section_title_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
