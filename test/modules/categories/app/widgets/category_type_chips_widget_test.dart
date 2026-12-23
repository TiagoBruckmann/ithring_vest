import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/category_type_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_type_chips_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpChips( WidgetTester tester, { CategoryTypeEnum selected = CategoryTypeEnum.essential, ValueChanged<CategoryTypeEnum>? onSelected } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: CategoryTypeChipsWidget(
          selected: selected,
          onSelected: onSelected,
        ),
      ),
    );
  }

  ChoiceChip chip( WidgetTester tester, String label ) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));

  group( 'CategoryTypeChipsWidget', () {
    testWidgets( 'should render one chip per type colored by kind with only the selected one active', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester, selected: CategoryTypeEnum.revenue, onSelected: ( _ ) {});
      final colors = AppSemanticColors.of(tester.element(find.byType(CategoryTypeChipsWidget)));

      // Assert
      expect(find.byType(ChoiceChip), findsNWidgets(CategoryTypeEnum.values.length));
      expect(chip(tester, "Receita").selected, isTrue);
      expect(chip(tester, "Essencial").selected, isFalse);
      expect(chip(tester, "Não essencial").selected, isFalse);
      expect(chip(tester, "Receita").labelStyle?.color, colors.revenue);
      expect(chip(tester, "Essencial").labelStyle?.color, colors.essentialExpense);
      expect(chip(tester, "Não essencial").labelStyle?.color, colors.nonEssentialExpense);
    } );

    testWidgets( 'should fade the chips that are not selected', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester, selected: CategoryTypeEnum.revenue, onSelected: ( _ ) {});

      // Assert
      double opacityOf( String label ) {
        return tester.widget<AnimatedOpacity>(find.ancestor(of: find.widgetWithText(ChoiceChip, label), matching: find.byType(AnimatedOpacity))).opacity;
      }

      expect(opacityOf("Receita"), 1);
      expect(opacityOf("Essencial"), CategoryTypeChipsWidget.unselectedOpacity);
      expect(opacityOf("Não essencial"), CategoryTypeChipsWidget.unselectedOpacity);
    } );

    testWidgets( 'should notify the tapped type', ( tester ) async {
      // Arrange
      CategoryTypeEnum? tapped;
      await pumpChips(tester, onSelected: ( type ) => tapped = type);

      // Act
      await tester.tap(find.text("Não essencial"));
      await tester.pump();

      // Assert
      expect(tapped, CategoryTypeEnum.nonEssential);
    } );

    testWidgets( 'should disable the chips without onSelected', ( tester ) async {
      // Arrange / Act
      await pumpChips(tester);

      // Assert
      for ( final label in ["Receita", "Essencial", "Não essencial"] ) {
        expect(chip(tester, label).onSelected, isNull);
      }
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'CategoryTypeChipsWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(CategoryTypeChipsWidget(selected: CategoryTypeEnum.essential, onSelected: ( _ ) {})),
        themeMode: mode,
      );

      await expectGolden(tester, "category_type_chips_widget", mode, finder: find.byKey(goldenBoxKey));
    }, tags: ['golden'] );
  }
}
