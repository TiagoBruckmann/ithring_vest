import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:ithring_vest/design_system/widgets/no_ethernet_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  late FakeConnectionMobx connectionMobx;

  setUp( () {
    connectionMobx = FakeConnectionMobx();
    getIt.registerSingleton<ConnectionMobx>( connectionMobx );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  const openKey = Key( 'open_page' );
  const bottomBarKey = Key( 'bottom_bar' );

  /// Pushes [page] over a root page, so popping it is possible.
  Future<void> pumpPushed( WidgetTester tester, Widget page, { bool settle = true } ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: Builder(
          builder: ( context ) => Center(
            child: ElevatedButton(
              key: openKey,
              onPressed: () => Navigator.of( context ).push( MaterialPageRoute<void>( builder: ( _ ) => page ) ),
              child: const Text( 'root' ),
            ),
          ),
        ),
      ),
    );
    await tester.tap( find.byKey( openKey ) );
    if ( settle ) {
      await tester.pumpAndSettle();
      return;
    }

    await tester.pump();
    await tester.pump( const Duration( milliseconds: 500 ) );
  }

  Future<void> pressBack( WidgetTester tester ) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  group( 'VerifyConnectionWidget layout', () {
    testWidgets( 'should show the child with the padding and listen to the connectivity', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const VerifyConnectionWidget(
          keyAppBar: 'pages.wallet.app_bar',
          bodyPadding: 24,
          bottomNavigationBar: SizedBox( key: bottomBarKey, height: 10 ),
          child: Text( 'content' ),
        ),
      );

      // Assert
      expect( find.text( 'content' ), findsOneWidget );
      expect( find.text( 'Carteira' ), findsOneWidget );
      expect( find.byKey( bottomBarKey ), findsOneWidget );
      expect( find.byType( FloatingActionButton ), findsNothing );
      expect( find.byType( NoEthernetWidget ), findsNothing );
      expect( connectionMobx.listenCalls, greaterThanOrEqualTo( 1 ) );
      final padding = tester.widget<Padding>( find.ancestor( of: find.text( 'content' ), matching: find.byType( Padding ) ).first );
      expect( padding.padding, const EdgeInsets.all( 24 ) );
    } );

    testWidgets( 'should show the no connection page and hide the bottom bar when offline', ( tester ) async {
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      runInAction( () => connectionMobx.isValidConnection = false );

      // Act
      await timers.run( () => pumpApp(
        tester,
        const VerifyConnectionWidget(
          bottomNavigationBar: SizedBox( key: bottomBarKey, height: 10 ),
          child: Text( 'content' ),
        ),
      ) );

      // Assert
      expect( find.byType( NoEthernetWidget ), findsOneWidget );
      expect( find.text( 'content' ), findsNothing );
      expect( find.byKey( bottomBarKey ), findsNothing );
      timers.cancelAll();
    } );

    testWidgets( 'should come back to the child when the connection returns', ( tester ) async {
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      runInAction( () => connectionMobx.isValidConnection = false );
      await timers.run( () => pumpApp( tester, const VerifyConnectionWidget( child: Text( 'content' ) ) ) );

      // Act
      runInAction( () => connectionMobx.isValidConnection = true );
      await timers.run( () => tester.pump() );

      // Assert
      expect( find.text( 'content' ), findsOneWidget );
      expect( find.byType( NoEthernetWidget ), findsNothing );
      timers.cancelAll();
    } );

    testWidgets( 'should translate the title with the params when there is no secondary title', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const VerifyConnectionWidget(
          keyAppBar: 'title {name}',
          appBarParams: {'name': 'Murtagh'},
          titleColor: Colors.red,
          child: SizedBox.shrink(),
        ),
      );

      // Assert
      final title = tester.widget<Text>( find.descendant( of: find.byType( AppBar ), matching: find.byType( Text ) ) );
      expect( title.textSpan?.toPlainText(), 'title Murtagh' );
      expect( title.style?.color, Colors.red );
    } );

    testWidgets( 'should append the secondary title and ignore the params', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const VerifyConnectionWidget(
          keyAppBar: 'title {name} ',
          secondaryKeyAppBar: 'Account',
          appBarParams: {'name': 'Murtagh'},
          child: SizedBox.shrink(),
        ),
      );

      // Assert
      final title = tester.widget<Text>( find.descendant( of: find.byType( AppBar ), matching: find.byType( Text ) ) );
      expect( title.textSpan?.toPlainText(), contains( 'Account' ) );
      expect( title.textSpan?.toPlainText(), isNot( contains( 'Murtagh' ) ) );
      expect( title.style?.fontSize, 15 );
    } );

    testWidgets( 'should show the actions and the drawer', ( tester ) async {
      // Arrange / Act
      await pumpApp(
        tester,
        const VerifyConnectionWidget(
          actionWidgets: [Icon( Icons.settings )],
          drawer: Drawer( child: Text( 'drawer' ) ),
          child: SizedBox.shrink(),
        ),
      );

      // Assert
      expect( find.byIcon( Icons.settings ), findsOneWidget );
      expect( tester.widget<Scaffold>( find.byType( Scaffold ) ).drawer, isNotNull );
    } );

    testWidgets( 'should show the mini FAB and call its function', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp( tester, VerifyConnectionWidget( fabFunction: () => taps++, child: const SizedBox.shrink() ) );

      // Act
      await tester.tap( find.byType( FloatingActionButton ) );

      // Assert
      expect( tester.widget<FloatingActionButton>( find.byType( FloatingActionButton ) ).mini, isTrue );
      expect( taps, 1 );
    } );

    testWidgets( 'should cover the page with the loading overlay when loading', ( tester ) async {
      // Arrange / Act
      await pumpAppDeferred(
        tester,
        const VerifyConnectionWidget( isLoading: true, loadingMessage: 'loading', child: Text( 'content' ) ),
      );

      // Assert
      expect( tester.widget<LoadingOverlayWidget>( find.byType( LoadingOverlayWidget ) ).isLoading, isTrue );
      expect( find.byType( CircularProgressIndicator ), findsOneWidget );
      expect( find.text( 'loading' ), findsOneWidget );
    } );
  } );

  group( 'VerifyConnectionWidget back navigation', () {
    testWidgets( 'should pop normally when canPop is true and there is no pop function', ( tester ) async {
      // Arrange
      await pumpPushed( tester, const VerifyConnectionWidget( child: Text( 'content' ) ) );

      // Act
      await pressBack( tester );

      // Assert
      expect( find.text( 'content' ), findsNothing );
      expect( find.text( 'root' ), findsOneWidget );
    } );

    testWidgets( 'should pop and then call the pop function when canPop is true', ( tester ) async {
      // Arrange
      var calls = 0;
      await pumpPushed( tester, VerifyConnectionWidget( popFunction: () => calls++, child: const Text( 'content' ) ) );

      // Act
      await pressBack( tester );

      // Assert
      expect( find.text( 'root' ), findsOneWidget );
      expect( calls, 1 );
    } );

    testWidgets( 'should only call the pop function when canPop is false', ( tester ) async {
      // Arrange
      var calls = 0;
      await pumpPushed( tester, VerifyConnectionWidget( canPop: false, popFunction: () => calls++, child: const Text( 'content' ) ) );

      // Act
      await pressBack( tester );

      // Assert
      expect( calls, 1 );
      expect( find.text( 'content' ), findsOneWidget );
    } );

    testWidgets( 'should pop through the navigation when canPop is false without pop function', ( tester ) async {
      // Arrange
      await pumpPushed( tester, const VerifyConnectionWidget( canPop: false, child: Text( 'content' ) ) );

      // Act
      await pressBack( tester );

      // Assert
      expect( find.text( 'content' ), findsNothing );
      expect( find.text( 'root' ), findsOneWidget );
    } );

    testWidgets( 'should block the back button while loading when canPop is false', ( tester ) async {
      // Arrange
      await pumpPushed( tester, const VerifyConnectionWidget( canPop: false, isLoading: true, child: Text( 'content' ) ), settle: false );

      // Act
      await tester.binding.handlePopRoute();
      await tester.pump();

      // Assert
      expect( find.text( 'content' ), findsOneWidget );
    } );
  } );

  group( 'VerifyConnectionWidget title tap', () {
    testWidgets( 'should call onTitleTap when the title is tapped, as a button for accessibility', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp(
        tester,
        VerifyConnectionWidget(
          keyAppBar: 'pages.dashboard.greetings.morning',
          secondaryKeyAppBar: 'Murtagh!',
          onTitleTap: () => taps++,
          child: const SizedBox.shrink(),
        ),
      );

      // Act
      await tester.tap( find.textContaining( 'Murtagh!', findRichText: true ) );
      await tester.pumpAndSettle();

      // Assert
      expect( taps, 1 );
      expect( find.byType( InkWell ), findsOneWidget );
      expect( tester.getSize( find.byType( InkWell ) ).height, greaterThanOrEqualTo( 48 ) );
      expect( find.byWidgetPredicate( ( widget ) => widget is Semantics && widget.properties.button == true ), findsOneWidget );
    } );

    testWidgets( 'should keep a plain title without onTitleTap', ( tester ) async {
      // Act
      await pumpApp(
        tester,
        const VerifyConnectionWidget(
          keyAppBar: 'pages.dashboard.greetings.morning',
          child: SizedBox.shrink(),
        ),
      );

      // Assert
      expect( find.byType( InkWell ), findsNothing );
    } );
  } );
}
