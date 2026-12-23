import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/category_filter_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_filter_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpChips( WidgetTester tester, { CategoryFilterEnum selected = CategoryFilterEnum.all, ValueChanged<CategoryFilterEnum>? onSelected } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: CategoryFilterChipsWidget(
          selected: selected,
          onSelected: onSelected ?? ( _ ) {},
        ),
      ),
    );
  }

  ChoiceChip chip( WidgetTester tester, String label ) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

  group( 'CategoryFilterChipsWidget', () {
    testWidgets( 'should render one chip per filter with only the selected one active', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester, selected: CategoryFilterEnum.essential);

      // Assert
      expect(find.byType(ChoiceChip), findsNWidgets(CategoryFilterEnum.values.length));
      expect(chip(tester, "Essenciais").selected, isTrue);
      expect(chip(tester, "Todas").selected, isFalse);
      expect(chip(tester, "Não essenciais").selected, isFalse);
      expect(chip(tester, "Receitas").selected, isFalse);
    } );

    testWidgets( 'should color each chip with its category kind', ( tester ) async {
      // Arrange
      await pumpChips(tester);
      final colors = AppSemanticColors.of(tester.element(find.byType(CategoryFilterChipsWidget)));

      // Assert
      expect(chip(tester, "Essenciais").labelStyle?.color, colors.essentialExpense);
      expect(chip(tester, "Não essenciais").labelStyle?.color, colors.nonEssentialExpense);
      expect(chip(tester, "Receitas").labelStyle?.color, colors.revenue);
    } );

    testWidgets( 'should notify the tapped filter', ( tester ) async {
      // Arrange
      CategoryFilterEnum? tapped;
      await pumpChips(tester, onSelected: ( filter ) => tapped = filter);

      // Act
      await tester.ensureVisible(find.text("Receitas"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Receitas"));
      await tester.pump();

      // Assert
      expect(tapped, CategoryFilterEnum.revenue);
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'CategoryFilterChipsWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(CategoryFilterChipsWidget(selected: CategoryFilterEnum.essential, onSelected: ( _ ) {})),
        themeMode: mode,
      );

      await expectGolden(tester, "category_filter_chips_widget", mode, finder: find.byKey(goldenBoxKey));
    }, tags: ['golden'] );
  }
}
