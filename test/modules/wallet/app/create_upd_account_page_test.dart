import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_account_page.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page over a home route, as the wallet does, so the save can pop it.
  Future<void> openPage( WidgetTester tester, { AccountEntity? account } ) async {
    await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...WalletRoute.getInstance().routes,
      ],
    );
    unawaited(Session.navigation.push(WalletPath().addAccount, object: account));
    await tester.pumpAndSettle();
  }

  Future<void> confirmDialog( WidgetTester tester, { bool confirm = true } ) async {
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(confirm ? find.byType(TextButton).last : find.byType(TextButton).first);
    await tester.pumpAndSettle();
  }

  group( 'CreateUpdAccountPage', () {
    testWidgets( 'should load the form data and show no delete button when creating', ( tester ) async {
      // Arrange / Act
      await openPage(tester);

      // Assert
      expect(find.byType(CreateUpdAccountPage), findsOneWidget);
      expect(find.byType(RegisterAccountWidget), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(env.accountMobx.isUpdating, isFalse);
      verify(() => env.coinUseCase.getCoins()).called(1);
      verify(() => env.typeAccountUseCase.getAllTypeAccounts()).called(1);
    } );

    testWidgets( 'should fill the form with the account and show the delete button when editing', ( tester ) async {
      // Arrange
      final account = sampleWalletAccounts().first;

      // Act
      await openPage(tester, account: account);

      // Assert
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(env.accountMobx.isUpdating, isTrue);
      expect(env.accountMobx.nameController.text, "Nubank");
      expect(env.accountMobx.defaultCoin.acronym, "BRL");
    } );

    testWidgets( 'should delete the account and close the page when the deletion is confirmed', ( tester ) async {
      // Arrange
      final account = sampleAccount(id: "inter", name: "Inter", amount: 0);
      when(() => env.accountUseCase.deleteUserAccount(any())).thenAnswer((_) async => right(null));
      await openPage(tester, account: account);

      // Act
      await confirmDialog(tester);

      // Assert
      verify(() => env.accountUseCase.deleteUserAccount(account)).called(1);
      expect(find.byType(CreateUpdAccountPage), findsNothing);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the page and show the reason when the account cannot be deleted', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.deleteUserAccount(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.server")));
      await openPage(tester, account: sampleWalletAccounts().first);

      // Act
      await confirmDialog(tester);

      // Assert
      expect(find.byType(CreateUpdAccountPage), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should not delete when the deletion dialog is cancelled', ( tester ) async {
      // Arrange
      await openPage(tester, account: sampleWalletAccounts().first);

      // Act
      await confirmDialog(tester, confirm: false);

      // Assert
      verifyNever(() => env.accountUseCase.deleteUserAccount(any()));
      expect(find.byType(CreateUpdAccountPage), findsOneWidget);
    } );

    testWidgets( 'should close the page after the account is updated', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => right(null));
      await openPage(tester, account: sampleWalletAccounts().first);

      // Act
      await tester.ensureVisible(find.byType(DefaultButton));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(DefaultButton), matching: find.byType(ElevatedButton)));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.accountUseCase.updateUserAccount(any(), original: any(named: "original"))).called(1);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should deactivate the account and reload the cards, which may have been blocked', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => right(null));
      await openPage(tester, account: sampleAccount(id: "inter", name: "Inter", amount: 0));
      clearInteractions(env.cardUseCase);

      // Act
      await tester.ensureVisible(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DefaultButton));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(DefaultButton), matching: find.byType(ElevatedButton)));
      await tester.pumpAndSettle();

      // Assert
      final updated = verify(() => env.accountUseCase.updateUserAccount(captureAny(), original: any(named: "original"))).captured.single as AccountEntity;
      expect(updated.isBlocked, isTrue);
      verify(() => env.cardUseCase.getCards()).called(1);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the page and show the reason when the account cannot be deactivated', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.account_with_card_expense")));
      await openPage(tester, account: sampleWalletAccounts().first);

      // Act
      await tester.ensureVisible(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DefaultButton));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(DefaultButton), matching: find.byType(ElevatedButton)));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CreateUpdAccountPage), findsOneWidget);
      expect(find.text("Não é possível desativar uma conta quando ela ou uma subconta tem cartão ativo com gasto. Quite o gasto do cartão antes."), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should clear the form when the user goes back', ( tester ) async {
      // Arrange
      await openPage(tester, account: sampleWalletAccounts().first);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("home"), findsOneWidget);
      expect(env.accountMobx.isUpdating, isFalse);
      expect(env.accountMobx.nameController.text, isEmpty);
    } );
  } );
}
