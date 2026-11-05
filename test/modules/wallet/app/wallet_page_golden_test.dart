@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/modules/wallet/app/wallet_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(env.cardUseCase.getCards).thenAnswer((_) async => right([
      sampleCard(),
      sampleCard(id: "usd", name: "Avenue Card", coin: usd, limit: 100000, spent: 90000, isActive: false),
    ]));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'WalletPage golden with the main account expanded (${mode.name})', ( tester ) async {
      await pumpApp(tester, const WalletPage(), themeMode: mode);
      await tester.tap(find.text("Nubank"));
      await tester.pumpAndSettle();

      await expectGolden(tester, "wallet_page", mode);
    } );
  }
}
