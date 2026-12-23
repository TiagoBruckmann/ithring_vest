import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_importance_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  ChoiceChip chip( WidgetTester tester, String label ) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

  group( 'GoalImportanceChipsWidget', () {
    testWidgets( 'should show the three importances with the selected one marked', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: GoalImportanceChipsWidget(key: UniqueKey(), selected: GoalImportanceEnum.medium)));

      // Assert
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(chip(tester, "Alta").selected, isFalse);
      expect(chip(tester, "Média").selected, isTrue);
      expect(chip(tester, "Baixa").selected, isFalse);
      // Without a callback the chips are disabled.
      expect(chip(tester, "Alta").onSelected, isNull);
    } );

    testWidgets( 'should report the tapped importance', ( tester ) async {
      // Arrange
      GoalImportanceEnum? selected;
      await pumpApp(tester, Scaffold(
        body: GoalImportanceChipsWidget(selected: GoalImportanceEnum.medium, onSelected: ( value ) => selected = value),
      ));

      // Act
      await tester.tap(find.text("Alta"));
      await tester.pumpAndSettle();

      // Assert
      expect(selected, GoalImportanceEnum.high);
    } );
  } );
}
