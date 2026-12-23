import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app
      ..signIn(buildUser())
      ..accounts = [
        buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true),
        buildAccount(id: "savings", name: "Nubank", amount: 50000, typeAccount: "default_type_account.savings"),
      ]
      ..cards = [buildCard(id: "card", name: "Visa Gold", accountId: "main")];

    when(() => app.accountUseCase.createUserAccount(any(), user: any(named: "user"))).thenAnswer((invocation) async {
      final account = invocation.positionalArguments.first as AccountEntity;
      app.accounts = [...app.accounts, buildAccount(id: "new", name: account.name, amount: account.amountInCents)];
      return right(account);
    });
    when(() => app.cardUseCase.createCard(any(), user: any(named: "user"))).thenAnswer((invocation) async {
      final card = invocation.positionalArguments.first as CardEntity;
      app.cards = [...app.cards, card];
      return right(card);
    });
  } );

  tearDown( () => app.dispose() );

  String countLabel( int qtd, String key ) => "$qtd ${tr(key).toLowerCase()}";

  Future<void> openWallet( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.text(tr("shared.bottom_bar.wallet")));
  }

  Finder registerAccountButton() => find.widgetWithText(ElevatedButton, tr("pages.wallet.accounts.register_account"));

  Finder saveCardButton() => find.widgetWithText(ElevatedButton, tr("pages.login.register_card.btn"));

  group( 'Wallet flow', () {
    testWidgets( 'should list the accounts and the credit cards when the wallet is opened', ( tester ) async {
      // Act
      await openWallet(tester);

      // Assert
      expect(find.text(tr("pages.wallet.subtitle")), findsOneWidget);
      expect(find.text("Visa Gold"), findsOneWidget);
      expect(find.text("Itau"), findsOneWidget);
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text(formatCoin(150000)), findsWidgets);
      expect(find.text(countLabel(1, "pages.wallet.credit_card.cards")), findsOneWidget);
      expect(find.text(countLabel(2, "pages.wallet.accounts.title")), findsOneWidget);
      // Accounts were already loaded by the dashboard: loaded once per session.
      verify(app.accountUseCase.getUserAccounts).called(1);
      verify(app.cardUseCase.getCards).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should create an account and go back to the updated wallet', ( tester ) async {
      // Arrange
      await openWallet(tester);
      await tapVisible(tester, find.byType(FloatingActionButton));
      expect(registerAccountButton(), findsOneWidget);

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Inter");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(tr("default_type_account.savings")));
      await tapVisible(tester, registerAccountButton());

      // Assert
      expect(registerAccountButton(), findsNothing);
      expect(find.text("Inter"), findsOneWidget);
      expect(find.text(countLabel(3, "pages.wallet.accounts.title")), findsOneWidget);
      expect(find.text(tr("toast.success.account_created")), findsOneWidget);

      final account = verify(() => app.accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
      expect(account.name, "Inter");
      expect(account.amountInCents, 0);
      expect(account.typeAccount, savingsType.name);
      expect(account.father, isEmpty);
      expect(account.isDefault, isFalse);
      expect(account.coinAcronym, brl.acronym);
      expect(app.accountMobx.nameController.text, isEmpty);

      await finishFlow(tester);
    } );

    testWidgets( 'should never save a balance above the ceiling: the mask ignores digits beyond it', ( tester ) async {
      // Arrange
      await openWallet(tester);
      await tapVisible(tester, find.byType(FloatingActionButton));
      final amountField = find.byType(TextFormField).at(1);

      // Act: R$ 999.999.999.999,49 is the largest value the mask accepts (it rounds to check 12 integer digits);
      // a 15th digit would be above the ceiling and is ignored, keeping the last value.
      await tester.enterText(find.byType(TextFormField).at(0), "Inter");
      await tester.enterText(amountField, "99999999999949");
      await tester.pumpAndSettle();
      await tester.enterText(amountField, "999999999999999");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(tr("default_type_account.savings")));
      await tapVisible(tester, registerAccountButton());

      // Assert
      expect(find.text(tr("validations.invalid.amount_above_max")), findsNothing);
      final account = verify(() => app.accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
      expect(account.amountInCents, 99999999999949);
      expect(account.amountInCents, lessThanOrEqualTo(CoinFormatter.maxAmountInCents));

      await finishFlow(tester);
    } );

    testWidgets(
      'should save the typed initial balance in cents when creating the first account of the session',
      ( tester ) async {
        // Regression: the amount controller is created at the splash (no user yet); the create form
        // must rebuild it with the user currency, otherwise "25000" was saved as 2500000 (x100).

        // Arrange
        await openWallet(tester);
        await tapVisible(tester, find.byType(FloatingActionButton));

        // Act
        await tester.enterText(find.byType(TextFormField).at(0), "Inter");
        await tester.enterText(find.byType(TextFormField).at(1), "25000");
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(tr("default_type_account.savings")));
        await tapVisible(tester, registerAccountButton());

        // Assert
        final account = verify(() => app.accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
        expect(account.amountInCents, 25000);

        await finishFlow(tester);
      },
    );

    testWidgets( 'should stay on the form and show the error when creating the account fails', ( tester ) async {
      // Arrange
      when(() => app.accountUseCase.createUserAccount(any(), user: any(named: "user")))
          .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openWallet(tester);
      await tapVisible(tester, find.byType(FloatingActionButton));

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Inter");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(tr("default_type_account.savings")));
      await tapVisible(tester, registerAccountButton());

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(registerAccountButton(), findsOneWidget);
      expect(app.accounts, hasLength(2));

      await finishFlow(tester);
    } );

    testWidgets( 'should require the account type before creating the account', ( tester ) async {
      // Arrange
      await openWallet(tester);
      await tapVisible(tester, find.byType(FloatingActionButton));

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Inter");
      await tester.pumpAndSettle();
      await tapVisible(tester, registerAccountButton());

      // Assert
      expect(find.text(tr("validations.required.type_account")), findsOneWidget);
      verifyNever(() => app.accountUseCase.createUserAccount(any(), user: any(named: "user")));

      await finishFlow(tester);
    } );

    testWidgets( 'should create a credit card linked to the main account and go back to the wallet', ( tester ) async {
      // Arrange
      await openWallet(tester);
      await tapVisible(tester, find.text(tr("pages.wallet.credit_card.add_card")));
      expect(saveCardButton(), findsOneWidget);

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Black");
      await tester.enterText(find.byType(TextFormField).at(1), "500000");
      await tester.pumpAndSettle();
      await tapVisible(tester, saveCardButton());

      // Assert
      expect(saveCardButton(), findsNothing);
      expect(find.text("Black"), findsOneWidget);
      expect(find.text(countLabel(2, "pages.wallet.credit_card.cards")), findsOneWidget);

      final card = verify(() => app.cardUseCase.createCard(captureAny(), user: any(named: "user"))).captured.single as CardEntity;
      expect(card.accountId, "main");
      expect(card.valueLimitInCents, 500000);
      expect(card.coinAcronym, brl.acronym);
      expect(card.isActive, isTrue);

      await finishFlow(tester);
    } );

    testWidgets( 'should stay on the form and show the error when creating the credit card fails', ( tester ) async {
      // Arrange
      when(() => app.cardUseCase.createCard(any(), user: any(named: "user")))
          .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openWallet(tester);
      await tapVisible(tester, find.text(tr("pages.wallet.credit_card.add_card")));

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Black");
      await tester.enterText(find.byType(TextFormField).at(1), "500000");
      await tester.pumpAndSettle();
      await tapVisible(tester, saveCardButton());

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(saveCardButton(), findsOneWidget);
      expect(app.cards, hasLength(1));

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and keep the accounts when the credit cards cannot be loaded', ( tester ) async {
      // Arrange
      when(app.cardUseCase.getCards).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));

      // Act
      await openWallet(tester);

      // Assert
      expect(find.text(tr("toast.error.general")), findsOneWidget);
      expect(find.text("Itau"), findsOneWidget);
      expect(find.text("Visa Gold"), findsNothing);
      expect(find.text(countLabel(0, "pages.wallet.credit_card.cards")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should delete a card without spending and go back to the wallet', ( tester ) async {
      // Arrange
      when(() => app.cardUseCase.deleteCard(any())).thenAnswer((invocation) async {
        final card = invocation.positionalArguments.first as CardEntity;
        app.cards = app.cards.where((item) => item.id != card.id).toList();
        return right(null);
      });
      await openWallet(tester);
      await tapVisible(tester, find.text("Visa Gold"));

      // Act
      await tapVisible(tester, find.byIcon(Icons.delete_outline));
      expect(find.text(tr("modal.delete_card.subtitle")), findsOneWidget);
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.text(tr("pages.wallet.subtitle")), findsOneWidget);
      expect(find.text("Visa Gold"), findsNothing);
      expect(find.text(countLabel(0, "pages.wallet.credit_card.cards")), findsOneWidget);
      expect(find.text(tr("toast.success.card_deleted")), findsOneWidget);
      verify(() => app.cardUseCase.deleteCard(any())).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should not activate a card linked to an inactive account', ( tester ) async {
      // Arrange: the blocked card belongs to an account that is only in the inactive list
      app.inactiveAccounts = [buildAccount(id: "closed", name: "Closed", isBlocked: true)];
      app.cards = [buildCard(id: "card", name: "Visa Gold", accountId: "closed", isActive: false)];
      when(() => app.cardUseCase.updateCard(any(), isAccountBlocked: true)).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.card_inactive_account")));
      await openWallet(tester);
      await tapVisible(tester, find.text("Visa Gold"));

      // Act
      await tapVisible(tester, find.byType(Switch));
      await tapVisible(tester, saveCardButton());

      // Assert: stays on the form, linked to the same account
      final card = verify(() => app.cardUseCase.updateCard(captureAny(), isAccountBlocked: true)).captured.single as CardEntity;
      expect(card.isActive, isTrue);
      expect(card.accountId, "closed");
      expect(find.text(tr("toast.error.card_inactive_account")), findsOneWidget);
      expect(saveCardButton(), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should deactivate an account, block its card and show it only in the inactive filter', ( tester ) async {
      // Arrange: "Nubank" (the last account, without balance) has an active card without spending
      app.cards = [buildCard(id: "card", name: "Visa Gold", accountId: "savings")];
      when(() => app.accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((invocation) async {
        final account = invocation.positionalArguments.first as AccountEntity;
        app.accounts = app.accounts.where((item) => item.id != account.id).toList();
        app.inactiveAccounts = [buildAccount(id: account.id, name: account.name)];
        app.cards = [buildCard(id: "card", name: "Visa Gold", accountId: "savings", isActive: false)];
        return right(null);
      });
      await openWallet(tester);
      await tapVisible(tester, find.byIcon(Icons.edit_outlined).last);

      // Act
      await tapVisible(tester, find.byType(Switch));
      expect(find.text(tr("pages.wallet.accounts.inactive_account_title")), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(ElevatedButton, tr("pages.wallet.accounts.upd_account")));

      // Assert: back to the wallet, out of the active accounts and with the cards reloaded
      final updated = verify(() => app.accountUseCase.updateUserAccount(captureAny(), original: any(named: "original"))).captured.single as AccountEntity;
      expect(updated.isBlocked, isTrue);
      expect(find.text(tr("toast.success.account_updated")), findsOneWidget);
      expect(find.text(countLabel(1, "pages.wallet.accounts.title")), findsOneWidget);
      verify(app.cardUseCase.getCards).called(2);
      expect(app.cardMobx.cardsList.single.isActive, isFalse);

      // Act
      await tapVisible(tester, find.byIcon(Icons.filter_list));
      await tapVisible(tester, find.widgetWithText(CheckedPopupMenuItem<bool>, tr("pages.wallet.accounts.inactive_accounts")));

      // Assert
      expect(updated.name, "Nubank");
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("Itau"), findsNothing);

      await finishFlow(tester);
    } );

    testWidgets( 'should discard the form when going back and return home through the bottom bar', ( tester ) async {
      // Arrange
      await openWallet(tester);
      await tapVisible(tester, find.byType(FloatingActionButton));
      await tester.enterText(find.byType(TextFormField).at(0), "Draft");
      await tester.pumpAndSettle();

      // Act
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(tr("pages.wallet.subtitle")), findsOneWidget);
      expect(app.accountMobx.nameController.text, isEmpty);
      verifyNever(() => app.accountUseCase.createUserAccount(any(), user: any(named: "user")));

      // Act
      await tapVisible(tester, find.text(tr("shared.bottom_bar.home")));

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);

      await finishFlow(tester);
    } );
  } );
}
