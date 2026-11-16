import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';

import '../../helpers/pump_app.dart';

void main() {
  final dashboard = DashPath().dashboard;
  final wallet = WalletPath().wallet;
  final categories = CategoriesPath().categories;
  final createRelease = ReleasesPath().createRelease;

  Future<void> pumpBar( WidgetTester tester, { int selectedIndex = 0 } ) {
    return pumpApp(
      tester,
      Scaffold( bottomNavigationBar: BottomNavigationBarWidget( selectedIndex: selectedIndex ) ),
      routes: [dashboard, wallet, categories, createRelease],
    );
  }

  group( 'BottomNavigationBarWidget', () {
    testWidgets( 'should render the five items with the home item active by default', ( tester ) async {
      // Arrange
      await pumpApp( tester, const Scaffold( bottomNavigationBar: BottomNavigationBarWidget() ) );

      // Assert
      expect( find.byType( InkWell ), findsNWidgets( 5 ) );
      expect( find.byIcon( Icons.home_rounded ), findsOneWidget );
      expect( find.byIcon( Icons.account_balance_wallet_outlined ), findsOneWidget );
      expect( find.text( 'Início' ), findsOneWidget );
    } );

    testWidgets( 'should show the active icon only for the selected item', ( tester ) async {
      // Arrange
      await pumpBar( tester, selectedIndex: 3 );

      // Assert
      expect( find.byIcon( Icons.account_balance_wallet_rounded ), findsOneWidget );
      expect( find.byIcon( Icons.home_outlined ), findsOneWidget );
      expect( find.byIcon( Icons.home_rounded ), findsNothing );
    } );

    testWidgets( 'should go to the dashboard when home is tapped', ( tester ) async {
      // Arrange
      await pumpBar( tester, selectedIndex: 3 );

      // Act
      await tester.tap( find.byIcon( Icons.home_outlined ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( dashboard ) ), findsOneWidget );
    } );

    testWidgets( 'should go to the wallet when wallet is tapped', ( tester ) async {
      // Arrange
      await pumpBar( tester );

      // Act
      await tester.tap( find.byIcon( Icons.account_balance_wallet_outlined ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( wallet ) ), findsOneWidget );
    } );

    testWidgets( 'should go to the categories when categories is tapped', ( tester ) async {
      // Arrange
      await pumpBar( tester );

      // Act
      await tester.tap( find.byIcon( Icons.category_outlined ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( categories ) ), findsOneWidget );
    } );

    testWidgets( 'should open the release page when release is tapped', ( tester ) async {
      // Arrange
      await pumpBar( tester );

      // Act
      await tester.tap( find.byIcon( Icons.add_circle_outline ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( createRelease ) ), findsOneWidget );
    } );

    testWidgets( 'should show the categories item active when it is selected', ( tester ) async {
      // Arrange / Act
      await pumpBar( tester, selectedIndex: 4 );

      // Assert
      expect( find.byIcon( Icons.category ), findsOneWidget );
      expect( find.byIcon( Icons.category_outlined ), findsNothing );
    } );

    testWidgets( 'should stay on the page when the not implemented analysis item is tapped', ( tester ) async {
      // Arrange
      await pumpBar( tester );

      // Act
      await tester.tap( find.byIcon( Icons.pie_chart_outline_rounded ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.byType( BottomNavigationBarWidget ), findsOneWidget );
      expect( find.text( routePlaceholder( dashboard ) ), findsNothing );
      expect( find.text( routePlaceholder( wallet ) ), findsNothing );
      expect( find.text( routePlaceholder( categories ) ), findsNothing );
      expect( find.text( routePlaceholder( createRelease ) ), findsNothing );
    } );
  } );
}
