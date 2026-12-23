import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/wallet_section_title_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'WalletSectionTitleWidget', () {
    testWidgets( 'should show the translated title and the quantity with the lowercase feature name', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const Scaffold(
          body: WalletSectionTitleWidget(
            title: "pages.wallet.credit_card.title",
            featureName: "pages.wallet.credit_card.cards",
            qtdItems: 2,
          ),
        ),
      );

      // Assert
      expect(find.textContaining(RegExp(r'^2 [a-zà-ú ]+$')), findsOneWidget);
      expect(find.text("pages.wallet.credit_card.title"), findsNothing);
    } );

    testWidgets( 'should show zero items when the section is empty', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const Scaffold(
          body: WalletSectionTitleWidget(
            title: "pages.wallet.accounts.title",
            featureName: "pages.wallet.accounts.title",
            qtdItems: 0,
          ),
        ),
      );

      // Assert
      expect(find.textContaining(RegExp(r'^0 ')), findsOneWidget);
    } );
  } );
}
