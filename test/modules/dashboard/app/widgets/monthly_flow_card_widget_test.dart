import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/monthly_flow_type_enum.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/monthly_flow_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUp( () => Session.user = buildUser() );
  tearDown( () => Session.user = UserEntity.empty() );

  Future<void> pumpCard( WidgetTester tester, MonthlyFlowTypeEnum type, { bool isHidden = false } ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: MonthlyFlowCardWidget(
          title: "shared.revenues",
          amount: 1050099,
          monthlyFlowTypeEnum: type,
          isHidden: isHidden,
        ),
      ),
    );
  }

  group( 'MonthlyFlowCardWidget', () {
    testWidgets( 'should show the value formatted in the user currency when it is visible', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, MonthlyFlowTypeEnum.revenues);

      // Assert
      expect(find.text("R\$ 10.500,99"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'R\$ 10\.500,99')), findsOneWidget);
    } );

    testWidgets( 'should mask the value when the values are hidden', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, MonthlyFlowTypeEnum.expenses, isHidden: true);

      // Assert
      expect(find.text("••••••"), findsOneWidget);
      expect(find.text("R\$ 10.500,99"), findsNothing);
    } );

    testWidgets( 'should use the revenue, expense and investment colors of the theme', ( tester ) async {
      for ( final type in MonthlyFlowTypeEnum.values ) {
        // Arrange / Act
        await pumpCard(tester, type);
        final theme = Theme.of(tester.element(find.byType(MonthlyFlowCardWidget)));
        final text = tester.widget<Text>(find.text("R\$ 10.500,99"));

        // Assert
        final expected = switch ( type ) {
          MonthlyFlowTypeEnum.revenues => theme.primaryColor,
          MonthlyFlowTypeEnum.expenses => theme.colorScheme.error,
          MonthlyFlowTypeEnum.investments => theme.colorScheme.secondary,
        };
        expect(text.style?.color, expected);
      }
    } );
  } );
}
