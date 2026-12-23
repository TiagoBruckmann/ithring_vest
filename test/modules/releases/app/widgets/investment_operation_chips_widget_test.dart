import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_operation_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  const color = Colors.amber;

  Future<void> pumpChips( WidgetTester tester, { InvestmentOperationEnum selected = InvestmentOperationEnum.buy, ValueChanged<InvestmentOperationEnum>? onSelected } ) {
    return pumpApp(
      tester,
      Scaffold(
        // Built at runtime (not const) so the constructor is covered.
        body: InvestmentOperationChipsWidget(
          key: UniqueKey(),
          selected: selected,
          color: color,
          onSelected: onSelected ?? ( _ ) {},
        ),
      ),
    );
  }

  ChoiceChip chip( WidgetTester tester, String label ) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

  group( 'InvestmentOperationChipsWidget', () {
    testWidgets( 'should show the purchase and the sale with the selected one highlighted', ( tester ) async {
      // Act
      await pumpChips(tester);

      // Assert
      expect(chip(tester, "Compra").selected, isTrue);
      expect(chip(tester, "Venda").selected, isFalse);
      expect(chip(tester, "Compra").labelStyle?.color, color);
      expect(find.byIcon(Icons.add_shopping_cart_rounded), findsOneWidget);
      expect(find.byIcon(Icons.sell_outlined), findsOneWidget);
    } );

    testWidgets( 'should notify the operation tapped', ( tester ) async {
      // Arrange
      InvestmentOperationEnum? tapped;
      await pumpChips(tester, onSelected: ( operation ) => tapped = operation);

      // Act
      await tester.tap(find.text("Venda"));
      await tester.pumpAndSettle();

      // Assert
      expect(tapped, InvestmentOperationEnum.sell);
    } );

    testWidgets( 'should offer touch targets of at least 48 dp', ( tester ) async {
      // Act
      await pumpChips(tester, selected: InvestmentOperationEnum.sell);

      // Assert
      expect(chip(tester, "Venda").selected, isTrue);
      expect(tester.getSize(find.widgetWithText(ChoiceChip, "Compra")).height, greaterThanOrEqualTo(48));
    } );
  } );
}
