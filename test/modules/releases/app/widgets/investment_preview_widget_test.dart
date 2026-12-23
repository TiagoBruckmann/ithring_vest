import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_preview_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  /// R$ 1.000,00 in 10 PETR4 shares.
  final petr = sampleAccount(id: "petr", name: "PETR4", amount: 100000, isInvestmentAccount: true, qtdStock: 10, hasQtdStock: true);

  late TextEditingController valueController;
  late TextEditingController quantityController;

  setUp( () {
    valueController = Session.fieldsFormatter.moneyController(0, leftSymbol: brl.symbol, thousandSeparator: brl.thousandSeparator, decimalSeparator: brl.decimalSeparator, precision: brl.decimalPlaces);
    quantityController = TextEditingController();
  } );

  tearDown( () {
    valueController.dispose();
    quantityController.dispose();
  } );

  Future<void> pumpPreview( WidgetTester tester, { AccountEntity? asset, InvestmentOperationEnum operation = InvestmentOperationEnum.buy } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: InvestmentPreviewWidget(
          key: UniqueKey(),
          asset: asset ?? petr,
          operation: operation,
          valueController: valueController,
          quantityController: quantityController,
          assetCoin: brl,
          color: Colors.amber,
        ),
      ),
    );
  }

  group( 'InvestmentPreviewWidget', () {
    testWidgets( 'should update the position while the value and the quantity are typed', ( tester ) async {
      // Arrange
      await pumpPreview(tester);
      expect(find.text("Informe o valor e a quantidade para ver a nova posição."), findsOneWidget);

      // Act
      valueController.text = "R\$ 500,00";
      quantityController.text = "2,5";
      await tester.pump();

      // Assert: R$ 1.500,00 in 12.5 shares = R$ 120,00 each.
      expect(find.text("PETR4 após o lançamento"), findsOneWidget);
      expect(find.text("Valor aplicado: R\$ 1.500,00"), findsOneWidget);
      expect(find.text("Quantidade: 12.5"), findsOneWidget);
      expect(find.text("Preço médio: R\$ 120,00"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp("PETR4 após o lançamento: Valor aplicado")), findsOneWidget);
    } );

    testWidgets( 'should keep the average price on a partial sale and warn about a sale above the position', ( tester ) async {
      // Arrange
      await pumpPreview(tester, operation: InvestmentOperationEnum.sell);

      // Act
      quantityController.text = "4";
      await tester.pump();

      // Assert
      expect(find.text("Valor aplicado: R\$ 600,00"), findsOneWidget);
      expect(find.text("Preço médio: R\$ 100,00"), findsOneWidget);

      // Act
      quantityController.text = "11";
      await tester.pump();

      // Assert
      expect(find.text("A venda é maior do que a posição do ativo."), findsOneWidget);
      expect(find.textContaining("Valor aplicado"), findsNothing);
    } );

    testWidgets( 'should ask for the quantity of a sale before warning about the position', ( tester ) async {
      // Act
      await pumpPreview(tester, operation: InvestmentOperationEnum.sell);

      // Assert: nothing typed yet is not a sale above the position.
      expect(find.text("Informe o valor e a quantidade para ver a nova posição."), findsOneWidget);
      expect(find.text("A venda é maior do que a posição do ativo."), findsNothing);
    } );

    testWidgets( 'should warn about a redemption above the invested value of an asset without quantity', ( tester ) async {
      // Arrange
      final cdb = sampleAccount(id: "cdb", name: "CDB", amount: 20000, isInvestmentAccount: true);
      await pumpPreview(tester, asset: cdb, operation: InvestmentOperationEnum.sell);

      // Act
      valueController.text = "R\$ 300,00";
      await tester.pump();

      // Assert
      expect(find.text("A venda é maior do que a posição do ativo."), findsOneWidget);
    } );

    testWidgets( 'should show only the invested value of an asset without quantity', ( tester ) async {
      // Arrange
      final cdb = sampleAccount(id: "cdb", name: "CDB", amount: 20000, isInvestmentAccount: true);
      await pumpPreview(tester, asset: cdb);

      // Act
      valueController.text = "R\$ 50,00";
      await tester.pump();

      // Assert
      expect(find.text("Valor aplicado: R\$ 250,00"), findsOneWidget);
      expect(find.textContaining("Quantidade"), findsNothing);
      expect(find.textContaining("Preço médio"), findsNothing);
    } );

    testWidgets( 'should show no average price when everything is sold', ( tester ) async {
      // Arrange
      await pumpPreview(tester, operation: InvestmentOperationEnum.sell);

      // Act
      quantityController.text = "10";
      await tester.pump();

      // Assert
      expect(find.text("Valor aplicado: R\$ 0,00"), findsOneWidget);
      expect(find.text("Quantidade: 0"), findsOneWidget);
      expect(find.textContaining("Preço médio"), findsNothing);
    } );
  } );
}
