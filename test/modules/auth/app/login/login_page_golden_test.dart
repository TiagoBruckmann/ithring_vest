@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/auth/app/login/login_page.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/secure_storage_mock.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
    mockSecureStorage({"login_email": "murtagh@example.com"});
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'LoginPage golden with the remembered e-mail (${mode.name})', ( tester ) async {
      await pumpApp(tester, const LoginPage(), themeMode: mode);
      await precacheImages(tester);

      await expectGolden(tester, "login_page", mode);
    } );
  }
}
