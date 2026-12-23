import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/core/routes/router_register.dart';
import 'package:ithring_vest/core/services/language_service.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart';
import 'package:ithring_vest/modules/auth/app/login/login_page.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:overlay_support/overlay_support.dart';

import '../../helpers/fixtures/user_fixtures.dart';
import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/secure_storage_mock.dart';

class _MockConnectionMobx extends Mock implements ConnectionMobx {}

void main() {
  final getIt = GetIt.instance;
  final router = RouterRegister.router;

  setUp( () {
    mockSecureStorage();

    final connectionMobx = _MockConnectionMobx();
    when( () => connectionMobx.isValidConnection ).thenReturn( true );
    when( connectionMobx.listenChangeConnectivityState ).thenAnswer( ( _ ) {} );
    getIt.registerSingleton<ConnectionMobx>( connectionMobx );
    getIt.registerFactory<LoginCubit>( () => LoginCubit( MockAuthUseCase(), MockUserMobx() ) );
  } );

  tearDown( () async {
    Session.user = UserEntity.empty();
    await getIt.reset();
  } );

  /// Runs the router parser (top-level redirect included) without building the destination page.
  Future<String> resolve( WidgetTester tester, String location ) async {
    late BuildContext context;
    await tester.pumpWidget( Builder(
      builder: ( builderContext ) {
        context = builderContext;
        return const SizedBox.shrink();
      },
    ) );

    final match = await router.routeInformationParser.parseRouteInformationWithDependencies(
      RouteInformation( uri: Uri.parse( location ) ),
      context,
    );
    return match.uri.path;
  }

  Future<void> pumpRouter( WidgetTester tester, String location ) async {
    tester.view.physicalSize = testScreenSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown( tester.view.reset );

    router.go( location );
    await tester.pumpWidget(
      OverlaySupport.global(
        child: MaterialApp.router(
          routerConfig: router,
          theme: Themes.lightTheme,
          locale: const Locale( 'pt', 'BR' ),
          supportedLocales: const [Locale( 'pt', 'BR' )],
          localizationsDelegates: [
            FlutterI18nDelegate(
              translationLoader: FileTranslationLoader(
                basePath: 'assets/languages',
                fallbackFile: 'pt',
                forcedLocale: const Locale( 'pt' ),
              ),
            ),
            const MaterialLocalisationsDelegate(),
            const CupertinoLocalisationsDelegate(),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group( 'RouterRegister.router', () {
    test( 'should start on the splash and use the session navigator key', () {
      // Assert
      expect( router.routeInformationProvider.value.uri.path, '/splash' );
      expect( router.routerDelegate.navigatorKey, same( Session.globalContext ) );
    } );
  } );

  group( 'RouterRegister redirect', () {
    testWidgets( 'should never redirect the splash', ( tester ) async {
      // Arrange
      Session.user = buildUser( isRegisterFinished: false );

      // Act / Assert
      expect( await resolve( tester, '/splash' ), '/splash' );
    } );

    testWidgets( 'should send a visitor without user to the presentation when the route is protected', ( tester ) async {
      // Arrange
      Session.user = UserEntity.empty();

      // Act / Assert
      expect( await resolve( tester, '/dashboard' ), '/presentation' );
      expect( await resolve( tester, '/wallet' ), '/presentation' );
    } );

    testWidgets( 'should let a visitor without user open the public routes', ( tester ) async {
      // Arrange
      Session.user = UserEntity.empty();

      // Act / Assert
      expect( await resolve( tester, '/presentation' ), '/presentation' );
      expect( await resolve( tester, '/login' ), '/login' );
      expect( await resolve( tester, '/register' ), '/register' );
    } );

    testWidgets( 'should treat a blank user id as no user', ( tester ) async {
      // Arrange
      Session.user = buildUser( id: '   ' );

      // Act / Assert
      expect( await resolve( tester, '/dashboard' ), '/presentation' );
    } );

    testWidgets( 'should keep a user with incomplete register on the register', ( tester ) async {
      // Arrange
      Session.user = buildUser( isRegisterFinished: false, stepMissing: 'accounts' );

      // Act / Assert
      expect( await resolve( tester, '/dashboard' ), '/register' );
      expect( await resolve( tester, '/login' ), '/register' );
      expect( await resolve( tester, '/register' ), '/register' );
    } );

    testWidgets( 'should send a registered user away from the public routes to the dashboard', ( tester ) async {
      // Arrange
      Session.user = buildUser();

      // Act / Assert
      expect( await resolve( tester, '/login' ), '/dashboard' );
      expect( await resolve( tester, '/presentation' ), '/dashboard' );
      expect( await resolve( tester, '/register' ), '/dashboard' );
    } );

    testWidgets( 'should let a registered user open the protected routes', ( tester ) async {
      // Arrange
      Session.user = buildUser();

      // Act / Assert
      expect( await resolve( tester, '/dashboard' ), '/dashboard' );
      expect( await resolve( tester, '/wallet' ), '/wallet' );
    } );
  } );

  group( 'RouterRegister errorBuilder', () {
    testWidgets( 'should show the not found page for unknown routes', ( tester ) async {
      // Arrange
      Session.user = buildUser();

      // Act
      await pumpRouter( tester, '/unknown-route' );

      // Assert
      expect( find.text( 'Tela não encontrada' ), findsOneWidget );
      expect( find.byType( Image ), findsOneWidget );
      expect( find.byType( ElevatedButton ), findsOneWidget );
    } );

    testWidgets( 'should go to the login when there is no user anymore', ( tester ) async {
      // Arrange
      Session.user = buildUser();
      await pumpRouter( tester, '/unknown-route' );
      Session.user = UserEntity.empty();

      // Act
      await tester.tap( find.byType( ElevatedButton ) );
      await tester.pumpAndSettle();

      // Assert
      expect( router.state.uri.path, '/login' );
      expect( find.byType( LoginPage ), findsOneWidget );
    } );

    testWidgets( 'should go to the dashboard when there is a logged user', ( tester ) async {
      // Arrange
      Session.user = buildUser();
      await pumpRouter( tester, '/unknown-route' );

      // Act
      await tester.tap( find.byType( ElevatedButton ) );
      await tester.pump();

      // Assert (the dashboard page itself is covered by its own tests; its stores are not registered here)
      expect( router.state.uri.path, '/dashboard' );
      expect( tester.takeException(), isNotNull );
    } );
  } );
}
