import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_icon_picker_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  final icons = [
    materialIcon(Icons.payments, color: 0xFF2E7D32),
    materialIcon(Icons.home, color: 0xFF1565C0),
    materialIcon(Icons.celebration),
  ];

  Future<void> pumpPicker( WidgetTester tester, { IconEntity? selected, ValueChanged<IconEntity>? onSelected } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: CategoryIconPickerWidget(
          icons: icons,
          selected: selected,
          onSelected: onSelected ?? ( _ ) {},
        ),
      ),
    );
  }

  Finder tiles() => find.descendant(of: find.byType(CategoryIconPickerWidget), matching: find.byType(InkWell));

  group( 'CategoryIconPickerWidget', () {
    testWidgets( 'should render one touch target of at least 48dp per icon', ( tester ) async {
      // Arrange / Act
      await pumpPicker(tester, selected: icons.first);

      // Assert
      expect(tiles(), findsNWidgets(3));
      for ( final element in tiles().evaluate() ) {
        final size = tester.getSize(find.byWidget(element.widget));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    } );

    testWidgets( 'should notify the tapped icon', ( tester ) async {
      // Arrange
      IconEntity? tapped;
      await pumpPicker(tester, onSelected: ( icon ) => tapped = icon);

      // Act
      await tester.tap(tiles().at(2));
      await tester.pump();

      // Assert
      expect(tapped, icons[2]);
    } );

    testWidgets( 'should describe each icon and the selected one for screen readers', ( tester ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await pumpPicker(tester, selected: icons[1]);

      // Assert
      expect(find.bySemanticsLabel("Ícone 1"), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel("Ícone 2")), isSemantics(isButton: true, isSelected: true));
      expect(tester.getSemantics(find.bySemanticsLabel("Ícone 3")), isSemantics(isButton: true, isSelected: false));
      handle.dispose();
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'CategoryIconPickerWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(CategoryIconPickerWidget(icons: icons, selected: icons[1], onSelected: ( _ ) {})),
        themeMode: mode,
      );

      await expectGolden(tester, "category_icon_picker_widget", mode, finder: find.byKey(goldenBoxKey));
    }, tags: ['golden'] );
  }
}
