import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/modules/releases/app/widgets/payment_method_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  /// Every method of the default collection, in the display order: wider than the screen.
  const allMethods = [
    pixMethod,
    creditMethod,
    debitMethod,
    PaymentMethodEntity(id: "money", name: "payment_method.money"),
    PaymentMethodEntity(id: "bank_slip", name: "payment_method.bank_slip"),
    PaymentMethodEntity(id: "voucher", name: "payment_method.voucher"),
    PaymentMethodEntity(id: "ted", name: "payment_method.ted"),
  ];

  const labels = ["Pix", "Crédito", "Débito", "Dinheiro", "Boleto", "Voucher", "TED"];

  const color = Colors.red;

  Future<void> pumpChips( WidgetTester tester, { PaymentMethodEntity? selected = pixMethod, ValueChanged<PaymentMethodEntity>? onSelected } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: PaymentMethodChipsWidget(
          paymentMethods: allMethods,
          selected: selected,
          color: color,
          onSelected: onSelected ?? ( _ ) {},
        ),
      ),
    );
  }

  ChoiceChip chip( WidgetTester tester, String label ) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

  group( 'PaymentMethodChipsWidget', () {
    testWidgets( 'should render one translated chip per method with only the selected one active', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester, selected: creditMethod);

      // Assert
      expect(find.byType(ChoiceChip), findsNWidgets(allMethods.length));
      for ( final label in labels ) {
        expect(chip(tester, label).selected, label == "Crédito");
      }
      expect(chip(tester, "Crédito").side?.color, color);
    } );

    testWidgets( 'should render no chip selected when there is no selected method', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester, selected: null);

      // Assert
      for ( final label in labels ) {
        expect(chip(tester, label).selected, isFalse);
      }
    } );

    testWidgets( 'should keep every chip in a single line that scrolls horizontally', ( tester ) async {
      // Arrange
      await pumpChips(tester);
      final scrollView = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
      final firstTop = tester.getTopLeft(find.text("Pix")).dy;

      // Assert: one line, and the last method starts outside the screen.
      expect(scrollView.scrollDirection, Axis.horizontal);
      for ( final label in labels ) {
        expect(tester.getTopLeft(find.text(label)).dy, firstTop);
      }
      expect(tester.getTopLeft(find.text("TED")).dx, greaterThan(testScreenSize.width));

      // Act
      await tester.drag(find.byType(SingleChildScrollView), const Offset(-1000, 0));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getTopRight(find.text("TED")).dx, lessThanOrEqualTo(testScreenSize.width));
      expect(tester.getTopLeft(find.text("TED")).dy, firstTop);
    } );

    testWidgets( 'should notify the method tapped, even one that needs scrolling', ( tester ) async {
      // Arrange
      final tapped = <PaymentMethodEntity>[];
      await pumpChips(tester, onSelected: tapped.add);

      // Act
      await tester.tap(find.text("Crédito"));
      await tester.ensureVisible(find.text("TED"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("TED"));
      await tester.pumpAndSettle();

      // Assert
      expect(tapped, [creditMethod, allMethods.last]);
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'PaymentMethodChipsWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(PaymentMethodChipsWidget(paymentMethods: allMethods, selected: creditMethod, color: color, onSelected: ( _ ) {})),
        themeMode: mode,
      );

      await expectGolden(tester, "payment_method_chips_widget", mode, finder: find.byKey(goldenBoxKey));
    }, tags: ['golden'] );
  }
}
