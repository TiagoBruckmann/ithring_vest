import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/ithring_vest_widget.dart';
import 'package:ithring_vest/modules/auth/app/splash/splash_page.dart';
import 'package:ithring_vest/modules/auth/routes/auth_path.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
  } );

  tearDown( () async => env.tearDown() );

  Future<void> pumpSplash( WidgetTester tester ) async {
    await pumpApp(
      tester,
      const SplashPage(),
      routes: [AuthPath.loginPath.presentation, AuthPath.registerPath.register, DashPath().dashboard],
    );
  }

  group( 'SplashPage', () {
    testWidgets( 'should show the logo and the slogan while the session is checked', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => env.authUseCase.verifyConnection()).thenAnswer((_) => completer.future);

      // Act
      await pumpSplash(tester);

      // Assert
      expect(find.byType(IthringVestWidget), findsOneWidget);
      expect(find.text("⧫"), findsOneWidget);
      expect(find.byType(Divider), findsNWidgets(2));
    } );

    testWidgets( 'should go to the presentation when there is no session', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.verifyConnection()).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.unauthorized")));

      // Act
      await pumpSplash(tester);

      // Assert
      expect(find.text(routePlaceholder(AuthPath.loginPath.presentation)), findsOneWidget);
    } );

    testWidgets( 'should go to the dashboard when the user finished the register', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.verifyConnection()).thenAnswer((_) async => right(buildUser()));

      // Act
      await pumpSplash(tester);

      // Assert
      expect(find.text(routePlaceholder(DashPath().dashboard)), findsOneWidget);
      verify(() => env.cubitUserMobx.setUser(buildUser())).called(1);
    } );

    testWidgets( 'should go to the register when the user did not finish it', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.verifyConnection()).thenAnswer((_) async => right(buildUser(isRegisterFinished: false, stepMissing: "accounts")));

      // Act
      await pumpSplash(tester);

      // Assert
      expect(find.text(routePlaceholder(AuthPath.registerPath.register)), findsOneWidget);
    } );
  } );
}
