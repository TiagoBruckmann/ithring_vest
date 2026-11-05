import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/auth/app/login/login_page.dart';
import 'package:ithring_vest/modules/auth/app/login/presentation_page.dart';
import 'package:ithring_vest/modules/auth/app/login/routes/login_route.dart';
import 'package:ithring_vest/modules/auth/app/register/register_page.dart';
import 'package:ithring_vest/modules/auth/app/register/routes/register_route.dart';
import 'package:ithring_vest/modules/auth/app/splash/routes/splash_route.dart';
import 'package:ithring_vest/modules/auth/app/splash/splash_page.dart';
import 'package:ithring_vest/modules/auth/routes/auth_path.dart';
import 'package:ithring_vest/modules/auth/routes/auth_route.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
  } );

  tearDown( () async => env.tearDown() );

  group( 'AuthPath', () {
    test( 'should expose the paths of every auth flow', () {
      expect(AuthPath.loginPath.presentation, "/presentation");
      expect(AuthPath.loginPath.login, "/login");
      expect(AuthPath.registerPath.register, "/register");
      expect(AuthPath.splashPath.splash, "/splash");
    } );
  } );

  group( 'AuthRoute', () {
    test( 'should be a singleton joining the register, splash and login routes', () {
      expect(identical(AuthRoute.getInstance(), AuthRoute.getInstance()), isTrue);
      expect(identical(LoginRoute.getInstance(), LoginRoute.getInstance()), isTrue);
      expect(identical(RegisterRoute.getInstance(), RegisterRoute.getInstance()), isTrue);
      expect(identical(SplashRoute.getInstance(), SplashRoute.getInstance()), isTrue);
      expect(AuthRoute.getInstance().routes, hasLength(4));
    } );

    final cases = <String, Type>{
      AuthPath.loginPath.presentation: PresentationPage,
      AuthPath.loginPath.login: LoginPage,
      AuthPath.registerPath.register: RegisterPage,
    };

    for ( final entry in cases.entries ) {
      testWidgets( 'should build ${entry.value} for ${entry.key}', ( tester ) async {
        // Arrange / Act
        await pumpRouterApp(tester, routes: AuthRoute.getInstance().routes, initialLocation: entry.key);

        // Assert
        expect(find.byType(entry.value), findsOneWidget);
      } );
    }

    testWidgets( 'should build the SplashPage for the splash path', ( tester ) async {
      // Arrange: the session check never finishes, so the splash stays on screen.
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => env.authUseCase.verifyConnection()).thenAnswer((_) => completer.future);

      // Act
      await pumpRouterApp(tester, routes: AuthRoute.getInstance().routes, initialLocation: AuthPath.splashPath.splash);

      // Assert
      expect(find.byType(SplashPage), findsOneWidget);
      expect(find.byType(Column), findsWidgets);
    } );
  } );
}
