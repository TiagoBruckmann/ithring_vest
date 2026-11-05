@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/auth/app/register/register_page.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'RegisterPage golden at the credentials step (${mode.name})', ( tester ) async {
      await pumpApp(tester, const RegisterPage(), themeMode: mode);

      await expectGolden(tester, "register_page", mode);
    } );
  }
}
