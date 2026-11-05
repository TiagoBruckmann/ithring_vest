import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_account_page.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_credit_card_page.dart';
import 'package:ithring_vest/modules/wallet/app/wallet_page.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_path.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_route.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  group( 'WalletPath', () {
    test( 'should expose the wallet paths', () {
      expect(WalletPath().wallet, "/wallet");
      expect(WalletPath().addAccount, "/add-account");
      expect(WalletPath().addCard, "/add-card");
      expect(identical(WalletPath(), WalletPath()), isTrue);
    } );
  } );

  group( 'WalletRoute', () {
    test( 'should be a singleton with the three wallet routes', () {
      expect(identical(WalletRoute.getInstance(), WalletRoute.getInstance()), isTrue);
      expect(WalletRoute.getInstance().routes, hasLength(3));
    } );

    testWidgets( 'should build the WalletPage for the wallet path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: WalletRoute.getInstance().routes, initialLocation: WalletPath().wallet);

      // Assert
      expect(find.byType(WalletPage), findsOneWidget);
    } );

    testWidgets( 'should build the account form with the account received as extra', ( tester ) async {
      // Arrange
      final account = sampleAccount();

      // Act
      await pumpRouterApp(tester, routes: WalletRoute.getInstance().routes, initialLocation: WalletPath().addAccount, initialExtra: account);

      // Assert
      final page = tester.widget<CreateUpdAccountPage>(find.byType(CreateUpdAccountPage));
      expect(page.account, account);
    } );

    testWidgets( 'should build the empty account form when there is no extra', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: WalletRoute.getInstance().routes, initialLocation: WalletPath().addAccount);

      // Assert
      expect(tester.widget<CreateUpdAccountPage>(find.byType(CreateUpdAccountPage)).account, isNull);
    } );

    testWidgets( 'should build the card form with the card received as extra', ( tester ) async {
      // Arrange
      final card = sampleCard();

      // Act
      await pumpRouterApp(tester, routes: WalletRoute.getInstance().routes, initialLocation: WalletPath().addCard, initialExtra: card);

      // Assert
      expect(tester.widget<CreateUpdCreditCardPage>(find.byType(CreateUpdCreditCardPage)).card, card);
    } );
  } );
}
