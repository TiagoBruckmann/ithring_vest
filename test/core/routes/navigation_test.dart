import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/navigation.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  const home = Text( 'home' );
  const routes = ['/first', '/second'];
  late Navigation navigation;

  setUp( () {
    navigation = Navigation();
  } );

  Future<void> pump( WidgetTester tester ) => pumpApp( tester, home, routes: routes );

  group( 'Navigation.canPop', () {
    testWidgets( 'should be false on the initial route', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( navigation.canPop(), isFalse );
    } );
  } );

  group( 'Navigation.push / pop', () {
    testWidgets( 'should push the route and complete with the object informed on pop', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act
      final result = navigation.push( '/first', object: 'extra' );
      await tester.pumpAndSettle();
      final canPopAfterPush = navigation.canPop();
      navigation.pop( object: 'result' );
      await tester.pumpAndSettle();

      // Assert
      expect( canPopAfterPush, isTrue );
      expect( await result, 'result' );
      expect( find.text( 'home' ), findsOneWidget );
    } );

    testWidgets( 'should pop as many routes as informed in qtdPop', ( tester ) async {
      // Arrange
      await pump( tester );
      navigation.push( '/first' ).ignore();
      await tester.pumpAndSettle();
      navigation.push( '/second' ).ignore();
      await tester.pumpAndSettle();

      // Act
      navigation.pop( qtdPop: 2 );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'home' ), findsOneWidget );
      expect( navigation.canPop(), isFalse );
    } );
  } );

  group( 'Navigation.go', () {
    testWidgets( 'should replace the stack with the informed route', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act
      navigation.go( '/second', object: 'extra' );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( '/second' ) ), findsOneWidget );
      expect( navigation.canPop(), isFalse );
    } );
  } );

  group( 'Navigation.backAll', () {
    testWidgets( 'should do nothing when there is nothing to pop', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act
      navigation.backAll();
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'home' ), findsOneWidget );
    } );

    testWidgets( 'should pop every pushed route', ( tester ) async {
      // Arrange
      await pump( tester );
      navigation.push( '/first' ).ignore();
      await tester.pumpAndSettle();
      navigation.push( '/second' ).ignore();
      await tester.pumpAndSettle();

      // Act
      navigation.backAll();
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'home' ), findsOneWidget );
      expect( navigation.canPop(), isFalse );
    } );
  } );
}
