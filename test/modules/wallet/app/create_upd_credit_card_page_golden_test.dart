@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_credit_card_page.dart';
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
    testWidgets( 'CreateUpdCreditCardPage golden editing a card (${mode.name})', ( tester ) async {
      await pumpApp(tester, CreateUpdCreditCardPage(card: sampleCard()), themeMode: mode);

      await expectGolden(tester, "create_upd_credit_card_page", mode);
    } );
  }
}
