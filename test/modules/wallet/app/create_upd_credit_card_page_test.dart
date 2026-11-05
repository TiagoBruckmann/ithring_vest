import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_credit_card_page.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_path.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(() => env.cardUseCase.isValidDates(any())).thenReturn(true);
  } );

  tearDown( () async => env.tearDown() );

  Future<void> openPage( WidgetTester tester, { CardEntity? card } ) async {
    await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...WalletRoute.getInstance().routes,
      ],
    );
    unawaited(Session.navigation.push(WalletPath().addCard, object: card));
    await tester.pumpAndSettle();
  }

  group( 'CreateUpdCreditCardPage', () {
    testWidgets( 'should open the empty form linked to the main account when creating', ( tester ) async {
      // Arrange / Act
      await openPage(tester);

      // Assert
      expect(find.byType(CreateUpdCreditCardPage), findsOneWidget);
      expect(find.byType(RegisterCreditCardWidget), findsOneWidget);
      expect(env.cardMobx.isUpdating, isFalse);
      expect(env.cardMobx.selectedAccount.id, "checking");
    } );

    testWidgets( 'should fill the form with the card when editing', ( tester ) async {
      // Arrange / Act
      await openPage(tester, card: sampleCard());

      // Assert
      expect(env.cardMobx.isUpdating, isTrue);
      expect(env.cardMobx.nameController.text, "Nubank Roxinho");
      expect(env.cardMobx.closedDate, 3);
      expect(env.cardMobx.dueDate, 10);
    } );

    testWidgets( 'should close the page after the card is updated', ( tester ) async {
      // Arrange
      when(() => env.cardUseCase.updateCard(any())).thenAnswer((_) async => right(null));
      await openPage(tester, card: sampleCard());

      // Act
      await tester.ensureVisible(find.byType(DefaultButton));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(DefaultButton), matching: find.byType(ElevatedButton)));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.cardUseCase.updateCard(any())).called(1);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should clear the form when the user goes back', ( tester ) async {
      // Arrange
      await openPage(tester, card: sampleCard());

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("home"), findsOneWidget);
      expect(env.cardMobx.isUpdating, isFalse);
      expect(env.cardMobx.nameController.text, isEmpty);
    } );
  } );
}
