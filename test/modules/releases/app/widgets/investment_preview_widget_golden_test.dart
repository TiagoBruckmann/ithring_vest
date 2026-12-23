@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_preview_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  /// R$ 1.000,00 in 10 PETR4 shares, buying 5 more for R$ 550,00.
  final petr = sampleAccount(id: "petr", name: "PETR4", amount: 100000, isInvestmentAccount: true, qtdStock: 10, hasQtdStock: true);

  for ( final mode in goldenModes ) {
    testWidgets( 'InvestmentPreviewWidget golden (${mode.name})', ( tester ) async {
      final value = TextEditingController(text: "R\$ 550,00");
      final quantity = TextEditingController(text: "5");
      final saleQuantity = TextEditingController(text: "11");
      addTearDown(value.dispose);
      addTearDown(quantity.dispose);
      addTearDown(saleQuantity.dispose);

      await pumpApp(
        tester,
        goldenBox(
          Builder(
            builder: ( context ) => SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InvestmentPreviewWidget(asset: petr, operation: InvestmentOperationEnum.buy, valueController: value, quantityController: quantity, assetCoin: brl, color: AppSemanticColors.of(context).investment),
                  InvestmentPreviewWidget(asset: petr, operation: InvestmentOperationEnum.sell, valueController: value, quantityController: saleQuantity, assetCoin: brl, color: AppSemanticColors.of(context).investment),
                ],
              ),
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "investment_preview_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
