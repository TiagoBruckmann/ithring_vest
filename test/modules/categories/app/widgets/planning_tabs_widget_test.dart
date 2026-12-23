import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/categories/app/widgets/planning_tabs_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'PlanningTabsWidget', () {
    testWidgets( 'should show the two tabs with the selected one marked', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: PlanningTabsWidget(key: UniqueKey(), selected: 1, onSelected: ( _ ) {})));

      // Assert
      expect(find.text("Categorias"), findsOneWidget);
      expect(find.text("Objetivos"), findsOneWidget);
      expect(find.byIcon(Icons.category_outlined), findsOneWidget);
      expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel("Objetivos")), isSemantics(isSelected: true, isButton: true));
      expect(tester.getSemantics(find.bySemanticsLabel("Categorias")), isSemantics(isSelected: false, isButton: true));
    } );

    testWidgets( 'should report the tapped tab', ( tester ) async {
      // Arrange
      final selected = <int>[];
      await pumpApp(tester, Scaffold(body: PlanningTabsWidget(selected: 0, onSelected: selected.add)));

      // Act
      await tester.tap(find.text("Objetivos"));
      await tester.tap(find.text("Categorias"));
      await tester.pumpAndSettle();

      // Assert
      expect(selected, [1, 0]);
    } );

    testWidgets( 'should keep the tabs at least 48 dp tall', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: PlanningTabsWidget(selected: 0, onSelected: ( _ ) {})));

      // Assert
      expect(tester.getSize(find.bySemanticsLabel("Categorias")).height, greaterThanOrEqualTo(48));
    } );
  } );
}
