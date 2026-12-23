import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  group( 'StrategyCardWidget', () {
    testWidgets( 'should show the planned share and the limit of each group in the month', ( tester ) async {
      // Act
      // Built at runtime (not const) so the constructor is covered.
      await pumpApp(tester, Scaffold(
        body: StrategyCardWidget(key: UniqueKey(), distribution: buildDistribution("2026-11"), user: buildUser(), onEdit: () {}),
      ));

      // Assert
      expect(find.text("Sua estratégia atual"), findsOneWidget);
      expect(find.text("50%"), findsOneWidget);
      expect(find.text("30%"), findsOneWidget);
      expect(find.text("20%"), findsOneWidget);
      expect(find.text("Limite: R\$ 5.000,00"), findsOneWidget);
      expect(find.text("Limite: R\$ 3.000,00"), findsOneWidget);
      expect(find.text("Limite: R\$ 2.000,00"), findsOneWidget);
      expect(find.text("Investimentos"), findsOneWidget);
      expect(find.bySemanticsLabel("Essenciais, 50%, Limite: R\$ 5.000,00"), findsOneWidget);
    } );

    testWidgets( 'should show zero limits when the month has no revenue', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(
        body: StrategyCardWidget(distribution: buildDistribution("2026-11", revenue: 0), user: buildUser(), onEdit: () {}),
      ));

      // Assert
      expect(find.text("Limite: R\$ 0,00"), findsNWidgets(3));
    } );

    testWidgets( 'should show a custom strategy', ( tester ) async {
      // Arrange
      const strategy = UserFinancialBalanceEntity(60, 25, 15);

      // Act
      await pumpApp(tester, Scaffold(
        body: StrategyCardWidget(distribution: buildDistribution("2026-11", strategy: strategy), user: buildUserWithStrategy(strategy), onEdit: () {}),
      ));

      // Assert
      expect(find.text("60%"), findsOneWidget);
      expect(find.text("25%"), findsOneWidget);
      expect(find.text("15%"), findsOneWidget);
      expect(find.text("Limite: R\$ 6.000,00"), findsOneWidget);
    } );

    testWidgets( 'should call onEdit when the edit action is tapped', ( tester ) async {
      // Arrange
      var edits = 0;
      await pumpApp(tester, Scaffold(
        body: StrategyCardWidget(distribution: buildDistribution("2026-11"), user: buildUser(), onEdit: () => edits++),
      ));

      // Act
      await tester.tap(find.text("Editar estratégia"));

      // Assert
      expect(edits, 1);
    } );
  } );
}
