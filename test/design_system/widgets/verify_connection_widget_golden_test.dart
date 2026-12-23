@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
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

  const page = VerifyConnectionWidget(
    keyAppBar: 'pages.wallet.app_bar',
    actionWidgets: [Icon( Icons.settings )],
    bottomNavigationBar: BottomNavigationBarWidget( selectedIndex: 3 ),
    child: Text( 'Lorem ipsum dolor sit amet.' ),
  );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'VerifyConnectionWidget online should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        VerifyConnectionWidget(
          keyAppBar: page.keyAppBar,
          actionWidgets: page.actionWidgets,
          bottomNavigationBar: page.bottomNavigationBar,
          fabFunction: () {},
          child: page.child,
        ),
        themeMode: entry.value,
      );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/verify_connection_widget_${entry.key}.png' ) );
    } );

    testWidgets( 'VerifyConnectionWidget offline should match the ${entry.key} golden', ( tester ) async {
      final timers = PeriodicTimerTracker();
      addTearDown( timers.cancelAll );

      // Arrange
      runInAction( () => connectionMobx.isValidConnection = false );
      await timers.run( () => pumpApp( tester, page, themeMode: entry.value ) );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/verify_connection_widget_offline_${entry.key}.png' ) );
      timers.cancelAll();
    } );
  }
}
