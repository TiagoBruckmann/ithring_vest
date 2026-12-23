@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/monthly_flow_type_enum.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/monthly_flow_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUp( () => Session.user = buildUser() );
  tearDown( () => Session.user = UserEntity.empty() );

  for ( final mode in goldenModes ) {
    testWidgets( 'MonthlyFlowCardWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          const SizedBox(
            width: 358,
            child: Row(
              spacing: 10,
              children: [
                Expanded(child: MonthlyFlowCardWidget(title: "shared.revenues", amount: 800000, monthlyFlowTypeEnum: MonthlyFlowTypeEnum.revenues)),
                Expanded(child: MonthlyFlowCardWidget(title: "shared.expenses", amount: 180000, monthlyFlowTypeEnum: MonthlyFlowTypeEnum.expenses, isHidden: true)),
              ],
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "monthly_flow_card_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
