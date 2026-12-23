@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_operation_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'InvestmentOperationChipsWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          Builder(
            builder: ( context ) => InvestmentOperationChipsWidget(
              selected: InvestmentOperationEnum.buy,
              color: AppSemanticColors.of(context).investment,
              onSelected: ( _ ) {},
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "investment_operation_chips_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
