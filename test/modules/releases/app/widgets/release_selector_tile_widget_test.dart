import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_selector_tile_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpTile(
    WidgetTester tester, {
    String? title = "Conta corrente",
    String subtitle = "pages.releases.current_balance",
    String amount = "R\$ 1.000,00",
    VoidCallback? onTap,
    double textScale = 1,
  } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ReleaseSelectorTileWidget(
            leading: const Icon(Icons.account_tree_outlined),
            title: title,
            subtitle: subtitle,
            amount: amount,
            emptyText: "pages.releases.no_account",
            onTap: onTap,
          ),
        ),
      ),
      textScale: textScale,
      screenSize: const Size( 320, 640 ),
    );
  }

  group( 'ReleaseSelectorTileWidget', () {
    testWidgets( 'should show the selection and open the options on tap', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpTile(tester, onTap: () => taps++);

      // Act
      await tester.tap(find.byType(ReleaseSelectorTileWidget));

      // Assert
      expect(taps, 1);
      expect(find.text("Conta corrente"), findsOneWidget);
      expect(find.text("R\$ 1.000,00"), findsOneWidget);
      expect(find.text("Saldo atual"), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    } );

    testWidgets( 'should show only the empty text when there is no selection', ( tester ) async {
      // Act
      await pumpTile(tester, title: null, amount: "");

      // Assert
      expect(find.text("Nenhuma conta ativa disponível."), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    } );

    testWidgets( 'should wrap a long subtitle without overflowing nor hiding the title', ( tester ) async {
      // Act
      await pumpTile(
        tester,
        title: "Nenhuma - conta independente",
        subtitle: "pages.brokerage_import.review.father_none",
        amount: "",
        onTap: () {},
      );

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text("Os novos ativos serão contas independentes"), findsOneWidget);
      expect(tester.getSize(find.text("Nenhuma - conta independente")).width, greaterThan(50));
    } );

    testWidgets( 'should fit the maximum amount with an enlarged font', ( tester ) async {
      // Act
      await pumpTile(tester, amount: "-R\$ 999.999.999.999,99", onTap: () {}, textScale: 2);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text("-R\$ 999.999.999.999,99"), findsOneWidget);
    } );
  } );
}
