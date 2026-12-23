@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:material_ui/material_ui.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'CategoryCardWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( Column( children: [CategoryCardWidget( category: buildCategory() ), CategoryCardWidget( category: buildCategory( isEssentialExpense: true, percentage: 8000 ) ), CategoryCardWidget( category: buildCategory( isRevenue: true, percentage: 10000 ) )] ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/category_card_widget_${entry.key}.png' ) );
    } );
  }
}
