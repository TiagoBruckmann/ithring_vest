import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/modules/wallet/app/wallet_page.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  Future<void> pumpWallet( WidgetTester tester ) async {
    await pumpApp(
      tester,
      WalletPage(key: UniqueKey()),
      routes: [WalletPath().addAccount, WalletPath().addCard],
    );
  }

  void stubWallet() {
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(() => env.cardUseCase.getCards()).thenAnswer((_) async => right([
      sampleCard(),
      sampleCard(id: "usd", name: "Avenue Card", coin: usd, limit: 100000, spent: 90000, isActive: false),
    ]));
  }

  Future<void> selectFilter( WidgetTester tester, String option ) async {
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<bool>, option));
    await tester.pumpAndSettle();
  }

  group( 'WalletPage', () {
    testWidgets( 'should load accounts and cards once and show them ordered by total', ( tester ) async {
      // Arrange
      stubWallet();

      // Act
      await pumpWallet(tester);

      // Assert
      verify(() => env.accountUseCase.getUserAccounts()).called(1);
      verify(() => env.cardUseCase.getCards()).called(1);
      expect(find.byType(CreditCardWidget), findsNWidgets(2));
      expect(find.byType(ExpansionTile), findsNWidgets(3));
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("Inter"), findsOneWidget);
      expect(find.text("Avenue"), findsOneWidget);
      // Aggregator of the father: own balance + BRL child (the USD child is not summed).
      expect(find.text("R\$ 2.000,00"), findsOneWidget);
      expect(find.text("\$ 999.99"), findsNWidgets(2));
    } );

    testWidgets( 'should show the empty sections when there are no accounts nor cards', ( tester ) async {
      // Arrange / Act
      await pumpWallet(tester);

      // Assert
      expect(find.byType(CreditCardWidget), findsNothing);
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.textContaining(RegExp(r'^0 ')), findsNWidgets(2));
    } );

    testWidgets( 'should show the error toasts when accounts and cards cannot be loaded', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      when(() => env.cardUseCase.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await pumpWallet(tester);

      // Assert
      expect(find.byIcon(Icons.error_outline), findsNWidgets(2));
      expect(find.byType(ExpansionTile), findsNothing);
      await dismissToasts(tester);
    } );

    testWidgets( 'should expand the father account and show its subaccounts and financial assets', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await tester.tap(find.text("Nubank"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Caixinha"), findsOneWidget);
      expect(find.text("AAPL"), findsOneWidget);
      expect(find.text("\$ 1,200.50"), findsOneWidget);
    } );

    testWidgets( 'should open the account form with the subaccount when it is tapped', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);
      await tester.tap(find.text("Nubank"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("Caixinha"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addAccount)), findsOneWidget);
    } );

    testWidgets( 'should open the account form with the financial asset when it is tapped', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);
      await tester.tap(find.text("Nubank"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("AAPL"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addAccount)), findsOneWidget);
    } );

    testWidgets( 'should open the account form to edit when the edit button is tapped', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addAccount)), findsOneWidget);
    } );

    testWidgets( 'should open the new account form when the add button is tapped', ( tester ) async {
      // Arrange
      await pumpWallet(tester);

      // Act
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addAccount)), findsOneWidget);
    } );

    testWidgets( 'should show only the inactive accounts when the filter is changed and go back to the active ones', ( tester ) async {
      // Arrange
      stubWallet();
      when(() => env.accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right([
        sampleAccount(id: "old", name: "Banco Antigo", amount: 0, isBlocked: true),
      ]));
      await pumpWallet(tester);

      // Act
      await selectFilter(tester, "Contas inativas");

      // Assert
      verify(() => env.accountUseCase.getUserAccounts(isBlockedFilter: true)).called(1);
      expect(find.text("Banco Antigo"), findsOneWidget);
      expect(find.text("Nubank"), findsNothing);
      expect(find.byType(ExpansionTile), findsOneWidget);
      // The cards section does not follow the accounts filter.
      expect(find.byType(CreditCardWidget), findsNWidgets(2));

      // Act
      await selectFilter(tester, "Contas ativas");

      // Assert
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("Banco Antigo"), findsNothing);
    } );

    testWidgets( 'should show the empty message when there are no inactive accounts', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await selectFilter(tester, "Contas inativas");

      // Assert
      expect(find.text("Você não tem contas inativas."), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
    } );

    testWidgets( 'should show a loading while the inactive accounts are loaded', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<AccountEntity>>>();
      stubWallet();
      when(() => env.accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) => completer.future);
      await pumpWallet(tester);

      // Act
      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<bool>, "Contas inativas"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text("Você não tem contas inativas."), findsNothing);

      // Act
      completer.complete(right([]));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Você não tem contas inativas."), findsOneWidget);
    } );

    testWidgets( 'should open the new card form when the add card button is tapped', ( tester ) async {
      // Arrange
      await pumpWallet(tester);

      // Act
      await tester.tap(find.byType(DefaultIconButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addCard)), findsOneWidget);
    } );

    testWidgets( 'should ask to close the app when the back button is pressed', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(WalletPage), findsOneWidget);
    } );
  } );

  group( 'WalletPage quotations', () {
    /// Broker (BRL) with a crypto child: 0.5 BTC typed with R$ 1.000,00 invested.
    List<AccountEntity> cryptoWallet() {
      return const AccountAggregator().buildHierarchy([
        sampleAccount(id: "broker", name: "Corretora", amount: 10000, isInvestmentAccount: true),
        sampleAccount(
          id: "btc",
          name: "Bitcoin wallet",
          father: "broker",
          amount: 100000,
          typeAccount: "default_type_account.bitcoin",
          isInvestmentAccount: true,
          qtdStock: 0.5,
        ).copyWith(cryptoTicker: "BTC"),
      ]);
    }

    /// Loads the quotations the way the dashboard does (the wallet only reads them).
    Future<void> loadQuotes( List<AccountEntity> hierarchy ) {
      return env.quoteMobx.loadQuotes(
        accounts: const AccountAggregator().flatten(hierarchy),
        categories: const [],
        userCoinAcronym: "BRL",
      );
    }

    Future<void> expandAccount( WidgetTester tester, String name ) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    testWidgets( 'should show the market value, the quantity and the invested value of a crypto account with a price', ( tester ) async {
      // Arrange
      stubQuotes(env.quoteRepo, rates: [buildRate("BTC", "BRL", "500000")]);
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(cryptoWallet()));
      await loadQuotes(cryptoWallet());
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Corretora");

      // Assert
      // 0.5 BTC x R$ 500.000,00 = R$ 250.000,00 (market); father total = R$ 100,00 + R$ 250.000,00.
      expect(find.text("R\$ 250.100,00"), findsOneWidget);
      expect(find.text("R\$ 250.000,00"), findsOneWidget);
      expect(find.text("Quantidade: 0.5"), findsOneWidget);
      expect(find.text("Valor aplicado"), findsOneWidget);
      expect(find.text("R\$ 1.000,00"), findsOneWidget);
      expect(find.text("Preço atual: "), findsOneWidget);
      expect(find.text("1 BTC = R\$ 500.000,00"), findsOneWidget);
      expect(find.textContaining("Cotação das"), findsOneWidget);
    } );

    testWidgets( 'should show the typed balance of a crypto account without a price', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(cryptoWallet()));
      await loadQuotes(cryptoWallet());
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Corretora");

      // Assert
      expect(env.quoteMobx.hasFailed, isTrue);
      expect(find.text("R\$ 1.000,00"), findsOneWidget);
      expect(find.text("Quantidade: 0.5"), findsOneWidget);
      expect(find.text("Valor aplicado"), findsNothing);
      expect(find.text("R\$ 250.000,00"), findsNothing);
      expect(find.text("Preço atual: "), findsOneWidget);
      expect(find.text("Indisponível"), findsOneWidget);
      expect(find.textContaining("Cotação indisponível"), findsOneWidget);
    } );

    testWidgets( 'should show the quotas of an asset that is not crypto', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Nubank");

      // Assert
      expect(find.text("10 Cotas"), findsOneWidget);
      expect(find.text("Valor aplicado"), findsNothing);
      // The asset is moved only by value: no average price.
      expect(find.text("Preço médio"), findsNothing);
    } );

    testWidgets( 'should show the average price of an asset moved by quantity', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(const AccountAggregator().buildHierarchy([
        sampleAccount(),
        sampleAccount(id: "petr", name: "PETR4", father: "checking", amount: 100050, isInvestmentAccount: true, qtdStock: 3, hasQtdStock: true),
        sampleAccount(id: "empty", name: "VALE3", father: "checking", amount: 0, isInvestmentAccount: true, hasQtdStock: true),
      ])));
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Nubank");

      // Assert: R$ 1.000,50 / 3 = R$ 333,50; without quantity there is no average price.
      expect(find.text("Preço médio"), findsOneWidget);
      expect(find.text("R\$ 333,50"), findsOneWidget);
    } );

    testWidgets( 'should show the rate of an independent account in another currency without expanding it', ( tester ) async {
      // Arrange
      stubWallet();
      stubQuotes(env.quoteRepo, rates: [buildRate("USD", "BRL", "5.389")]);
      await loadQuotes(sampleWalletAccounts());

      // Act
      await pumpWallet(tester);

      // Assert
      // Only "Avenue" (USD) is visible; the accounts in BRL show no quotation.
      expect(find.text("1 USD = R\$ 5,39"), findsOneWidget);
      expect(find.text("Cotação atual: "), findsOneWidget);
      expect(find.textContaining("Cotação das"), findsOneWidget);
    } );

    testWidgets( 'should show the rate of an asset in another currency', ( tester ) async {
      // Arrange
      stubWallet();
      stubQuotes(env.quoteRepo, rates: [buildRate("USD", "BRL", "5.389")]);
      await loadQuotes(sampleWalletAccounts());
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Nubank");

      // Assert
      // AAPL (asset) and Avenue (independent), both in USD.
      expect(find.text("1 USD = R\$ 5,39"), findsNWidgets(2));
      expect(find.text("Indisponível"), findsNothing);
    } );

    testWidgets( 'should show the rate of a subaccount in another currency', ( tester ) async {
      // Arrange
      final hierarchy = const AccountAggregator().buildHierarchy([
        sampleAccount(),
        sampleAccount(id: "wise", name: "Wise", father: "checking", amount: 5000, coin: usd),
      ]);
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy));
      stubQuotes(env.quoteRepo, rates: [buildRate("USD", "BRL", "5.389")]);
      await loadQuotes(hierarchy);
      await pumpWallet(tester);
      expect(find.text("1 USD = R\$ 5,39"), findsNothing);

      // Act
      await expandAccount(tester, "Nubank");

      // Assert
      expect(find.text("Wise"), findsOneWidget);
      expect(find.text("1 USD = R\$ 5,39"), findsOneWidget);
    } );

    testWidgets( 'should show the rate as unavailable without a quotation', ( tester ) async {
      // Arrange
      stubWallet();
      await pumpWallet(tester);

      // Act
      await expandAccount(tester, "Nubank");

      // Assert
      // AAPL (asset) and Avenue (independent), both in USD; no quotation was needed nor fetched.
      expect(find.text("Indisponível"), findsNWidgets(2));
      expect(find.textContaining("1 USD ="), findsNothing);
      expect(find.textContaining("Cotação das"), findsNothing);
    } );
  } );
}
