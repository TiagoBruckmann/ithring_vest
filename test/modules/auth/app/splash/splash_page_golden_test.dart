@Tags( ['golden'] )
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/auth/app/splash/splash_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
    // The session check never finishes, so the splash stays on screen.
    final completer = Completer<Either<Failure, UserEntity>>();
    when(env.authUseCase.verifyConnection).thenAnswer((_) => completer.future);
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'SplashPage golden (${mode.name})', ( tester ) async {
      await pumpApp(tester, const SplashPage(), themeMode: mode);
      await precacheImages(tester);

      await expectGolden(tester, "splash_page", mode);
    } );
  }
}
