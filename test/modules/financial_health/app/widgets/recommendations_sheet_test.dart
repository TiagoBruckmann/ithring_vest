import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/recommendations_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'RecommendationsSheet', () {
    testWidgets( 'should list every recommendation in order when opened', ( tester ) async {
      // Arrange
      await pumpApp(tester, Scaffold(
        body: Builder(
          builder: ( context ) => TextButton(
            onPressed: () => RecommendationsSheet.show(context, recommendations: const ["reduce_card_balance", "set_goal_deadlines"]),
            child: const Text("open"),
          ),
        ),
      ));

      // Act
      await tester.tap(find.text("open"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Dicas para você"), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(2));
      final first = tester.getTopLeft(find.text("Procure reduzir o saldo comprometido nos cartões."));
      final second = tester.getTopLeft(find.text("Estabeleça prazos para suas metas financeiras."));
      expect(first.dy, lessThan(second.dy));
    } );

    testWidgets( 'should build directly with a key', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: RecommendationsSheet(key: UniqueKey(), recommendations: const ["expenses_over_revenue"])));

      // Assert
      expect(find.text("Suas despesas estão superando suas receitas."), findsOneWidget);
    } );
  } );
}
