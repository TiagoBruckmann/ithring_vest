@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_account_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(sampleWalletAccounts()));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'CreateUpdAccountPage golden editing a BRL account (${mode.name})', ( tester ) async {
      await pumpApp(tester, CreateUpdAccountPage(account: sampleWalletAccounts().first), themeMode: mode);

      await expectGolden(tester, "create_upd_account_page", mode);
    } );
  }
}
