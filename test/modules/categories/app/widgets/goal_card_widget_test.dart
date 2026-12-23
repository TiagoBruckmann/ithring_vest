import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpCard( WidgetTester tester, GoalEntity goal, { int? accumulated, int progress = 0, VoidCallback? onTap } ) async {
    await pumpApp(tester, Scaffold(
      body: GoalCardWidget(
        key: UniqueKey(),
        goal: goal,
        accountName: "Nubank",
        accumulated: accumulated,
        progress: progress,
        onTap: onTap ?? () {},
      ),
    ));
  }

  LinearProgressIndicator bar( WidgetTester tester ) => tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));

  group( 'GoalCardWidget', () {
    testWidgets( 'should show the name, importance, account, progress, deadline and contribution', ( tester ) async {
      // Act
      await pumpCard(
        tester,
        buildGoal(importance: GoalImportanceEnum.high, deadline: DateTime.utc(2027, 6, 30, 12)),
        accumulated: 750000,
        progress: 7500,
      );

      // Assert
      final context = tester.element(find.byType(GoalCardWidget));
      final date = MaterialLocalizations.of(context).formatShortDate(DateTime.utc(2027, 6, 30, 12).toLocal());
      expect(find.text("Trip"), findsOneWidget);
      expect(find.text("Alta"), findsOneWidget);
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("R\$ 7.500,00 de R\$ 10.000,00 (75%)"), findsOneWidget);
      expect(find.text("Prazo: $date"), findsOneWidget);
      expect(find.text("Aporte mensal: R\$ 500,00"), findsOneWidget);
      expect(bar(tester).value, 0.75);
      expect(bar(tester).color, AppSemanticColors.of(context).pillarPlanning);
      expect(
        find.byWidgetPredicate(( widget ) => widget is Semantics && widget.properties.label == "Progresso de 75%"),
        findsOneWidget,
      );
    } );

    testWidgets( 'should show only the target without accumulated value, deadline nor contribution', ( tester ) async {
      // Act
      await pumpCard(tester, buildGoal(importance: GoalImportanceEnum.low, monthlyContribution: 0));

      // Assert
      expect(find.text("Baixa"), findsOneWidget);
      expect(find.text("Meta: R\$ 10.000,00 · valor acumulado indisponível"), findsOneWidget);
      expect(find.textContaining("Prazo:"), findsNothing);
      expect(find.textContaining("Aporte mensal:"), findsNothing);
      expect(bar(tester).value, 0);
    } );

    testWidgets( 'should call onTap when the card is tapped', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpCard(tester, buildGoal(), accumulated: 0, onTap: () => taps++);

      // Act
      await tester.tap(find.byType(GoalCardWidget));
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
    } );
  } );
}
