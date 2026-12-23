import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  Color? percentageColor( WidgetTester tester ) {
    return tester.widget<Text>( find.textContaining( '%' ) ).style?.color;
  }

  AppSemanticColors semantic( WidgetTester tester ) {
    return AppSemanticColors.of( tester.element( find.byType( CategoryCardWidget ) ) );
  }

  group( 'CategoryCardWidget', () {
    testWidgets( 'should show the spent value over the limit in the category currency', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory() ) ) );

      // Assert
      expect( find.textContaining( 'R\$' ), findsOneWidget );
      expect( find.text( 'R\$ 250,50 / R\$ 1.000,00' ), findsOneWidget );
      expect( find.byType( LinearProgressIndicator ), findsOneWidget );
    } );

    testWidgets( 'should calculate the percentage at runtime instead of using the stored one', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( valueSpent: 35000, percentage: 9900 ) ) ) );

      // Assert
      expect( find.text( '35%' ), findsOneWidget );
      final indicator = tester.widget<LinearProgressIndicator>( find.byType( LinearProgressIndicator ) );
      expect( indicator.value, closeTo( 0.35, 0.0001 ) );
    } );

    testWidgets( 'should show the real percentage and a full bar when the limit is exceeded', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( valueSpent: 150000 ) ) ) );

      // Assert
      expect( find.text( '150%' ), findsOneWidget );
      expect( tester.widget<LinearProgressIndicator>( find.byType( LinearProgressIndicator ) ).value, 1 );
    } );

    testWidgets( 'should show the kind and the monthly period of the category', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( isEssentialExpense: true ) ) ) );

      // Assert
      expect( find.text( 'Essencial • Mensal', findRichText: true ), findsOneWidget );
    } );

    testWidgets( 'should describe the whole card for screen readers', ( tester ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( isRevenue: true ) ) ) );

      // Assert
      expect( find.bySemanticsLabel( RegExp( r'Receita: R\$ 250,50 de R\$ 1.000,00, 25% usado$' ) ), findsOneWidget );
      handle.dispose();
    } );

    testWidgets( 'should use the non essential color when the category is not essential nor revenue', ( tester ) async {
      // Arrange
      final category = buildCategory();
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: category ) ) );

      // Assert
      final indicator = tester.widget<LinearProgressIndicator>( find.byType( LinearProgressIndicator ) );
      expect( indicator.color, semantic( tester ).nonEssentialExpense );
    } );

    testWidgets( 'should use the essential color when the category is essential', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( isEssentialExpense: true ) ) ) );

      // Assert
      final indicator = tester.widget<LinearProgressIndicator>( find.byType( LinearProgressIndicator ) );
      expect( indicator.color, semantic( tester ).essentialExpense );
    } );

    testWidgets( 'should use the revenue color when the category is a revenue', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( isRevenue: true, isEssentialExpense: true ) ) ) );

      // Assert
      final indicator = tester.widget<LinearProgressIndicator>( find.byType( LinearProgressIndicator ) );
      expect( indicator.color, semantic( tester ).revenue );
      expect( percentageColor( tester ), semantic( tester ).revenue );
    } );

    testWidgets( 'should format values without decimals when decimal_places is 0', ( tester ) async {
      // Arrange
      final category = buildCategory(
        coinSymbol: '¥',
        thousandSeparator: ',',
        decimalSeparator: '.',
        decimalPlaces: 0,
        coinAcronym: 'JPY',
        valueSpent: 0,
        percentage: 0,
      );
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: category ) ) );

      // Assert
      expect( find.textContaining( '¥' ), findsOneWidget );
      expect( find.textContaining( '1,000' ), findsOneWidget );
      expect( find.textContaining( '1,000.00' ), findsNothing );
    } );

    testWidgets( 'should tint the icon background with the icon color', ( tester ) async {
      // Arrange
      const icon = IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons', color: 0xFF336699 );
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory( icon: icon ) ) ) );

      // Assert
      final cards = tester.widgetList<Card>( find.byType( Card ) ).toList();
      expect( cards.last.color, const Color( 0xFF336699 ).withValues( alpha: 0.3 ) );
      expect( percentageColor( tester ), semantic( tester ).nonEssentialExpense );
    } );
    testWidgets( 'should call onTap when the card is tapped and expose it as a button', ( tester ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      int taps = 0;
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory(), onTap: () => taps++ ) ) );

      // Act
      await tester.tap( find.byType( ListTile ) );

      // Assert
      expect( taps, 1 );
      expect( tester.getSemantics( find.descendant( of: find.byType( CategoryCardWidget ), matching: find.byType( Card ) ).first ), isSemantics( isButton: true, hasTapAction: true ) );
      handle.dispose();
    } );

    testWidgets( 'should be read-only without onTap', ( tester ) async {
      // Arrange
      await pumpApp( tester, Scaffold( body: CategoryCardWidget( category: buildCategory() ) ) );

      // Assert
      expect( tester.widget<ListTile>( find.byType( ListTile ) ).onTap, isNull );
    } );
  } );
}
