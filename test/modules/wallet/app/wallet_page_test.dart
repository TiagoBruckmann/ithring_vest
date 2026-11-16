import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/modules/wallet/app/wallet_page.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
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
  } );

  tearDown( () async => env.tearDown() );

  Future<void> pumpWallet( WidgetTester tester ) async {
    await pumpApp(
      tester,
      const WalletPage(),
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
}
