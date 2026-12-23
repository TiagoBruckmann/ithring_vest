import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/quote_helpers.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late MockCardUseCase cardUseCase;
  late AccountMobx accountMobx;
  late CardMobx cardMobx;
  late int savedCalls;
  late int skipCalls;

  final mainAccount = buildAccount( id: 'main', amount: 10000, isDefault: true );
  final usdAccount = buildAccount( id: 'usd', amount: 5000, coin: usd );

  setUpAll( () {
    registerFallbackValue( const CardEntity.empty() );
    registerFallbackValue( buildUser() );
  } );

  setUp( () {
    Session.user = buildUser();
    savedCalls = 0;
    skipCalls = 0;
    cardUseCase = MockCardUseCase();
    accountMobx = AccountMobx( MockAccountUseCase(), MockTypeAccountUseCase(), MockCoinUseCase(), const AccountAggregator(), buildQuoteMobx() );
    cardMobx = CardMobx( cardUseCase, accountMobx );
    getIt.registerSingleton<CardMobx>( cardMobx );
    when( () => cardUseCase.isValidDates( any() ) ).thenReturn( true );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  void seedAccounts() {
    runInAction( () => accountMobx.accountList.addAll( [mainAccount, usdAccount] ) );
  }

  Future<void> pumpForm( WidgetTester tester, { bool isRegister = false } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: RegisterCreditCardWidget(
          isRegister: isRegister,
          onSaved: () => savedCalls++,
          onSkip: () => skipCalls++,
        ),
      ),
    );
  }

  Finder textFields() => find.byType( TextFormField );
  Finder dayMenus() => find.byType( PopupMenuButton<int> );
  Finder accountMenu() => find.byType( PopupMenuButton<AccountEntity> );

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible( finder );
    await tester.pumpAndSettle();
    await tester.tap( finder );
    await tester.pumpAndSettle();
  }

  Future<void> submit( WidgetTester tester ) async {
    await tapVisible( tester, find.byType( ElevatedButton ) );
    await tester.pump( const Duration( milliseconds: 500 ) );
  }

  Future<void> fillValidForm( WidgetTester tester ) async {
    await tester.enterText( textFields().first, 'Visa' );
    runInAction( () => cardMobx.limitController.updateValue( 1500 ) );
    await tester.pump();
  }

  group( 'RegisterCreditCardWidget layout', () {
    testWidgets( 'should show the register header and the skip option when registering the user', ( tester ) async {
      // Arrange / Act
      await pumpForm( tester, isRegister: true );

      // Assert
      expect( find.byType( RegisterHeaderWidget ), findsOneWidget );
      expect( find.byIcon( Icons.keyboard_double_arrow_right ), findsOneWidget );
      expect( find.byType( Switch ), findsNothing );
    } );

    testWidgets( 'should call onSkip when the skip option is tapped', ( tester ) async {
      // Arrange
      await pumpForm( tester, isRegister: true );

      // Act
      await tapVisible( tester, find.byIcon( Icons.keyboard_double_arrow_right ) );

      // Assert
      expect( skipCalls, 1 );
    } );

    testWidgets( 'should hide the card status when creating a card in the wallet', ( tester ) async {
      // Arrange / Act
      await pumpForm( tester );

      // Assert
      expect( find.byType( RegisterHeaderWidget ), findsNothing );
      expect( find.byIcon( Icons.keyboard_double_arrow_right ), findsNothing );
      expect( find.byType( Switch ), findsNothing );
      expect( find.text( '3' ), findsOneWidget );
      expect( find.text( '10' ), findsOneWidget );
    } );

    testWidgets( 'should show the active card status when updating a card', ( tester ) async {
      // Arrange
      runInAction( () => cardMobx.isUpdating = true );

      // Act
      await pumpForm( tester );

      // Assert
      expect( find.byIcon( Icons.check_circle ), findsOneWidget );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isTrue );
    } );

    testWidgets( 'should block the card when the switch is toggled', ( tester ) async {
      // Arrange
      runInAction( () => cardMobx.isUpdating = true );
      await pumpForm( tester );

      // Act
      await tapVisible( tester, find.byType( Switch ) );

      // Assert
      expect( cardMobx.isCardActive, isFalse );
      expect( find.byIcon( Icons.lock_open_outlined ), findsOneWidget );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isFalse );
    } );

    testWidgets( 'should disable the linked account when there are no accounts', ( tester ) async {
      // Arrange / Act
      await pumpForm( tester );

      // Assert
      expect( tester.widget<PopupMenuButton<AccountEntity>>( accountMenu() ).enabled, isFalse );
    } );

    testWidgets( 'should disable the linked account when updating a card', ( tester ) async {
      // Arrange
      seedAccounts();
      runInAction( () => cardMobx.isUpdating = true );

      // Act
      await pumpForm( tester );

      // Assert
      expect( tester.widget<PopupMenuButton<AccountEntity>>( accountMenu() ).enabled, isFalse );
      expect( tester.widget<TextFormField>( textFields().first ).enabled, isFalse );
    } );
  } );

  group( 'RegisterCreditCardWidget interactions', () {
    testWidgets( 'should select the closing and the due days', ( tester ) async {
      // Arrange
      await pumpForm( tester );

      // Act
      await tapVisible( tester, dayMenus().first );
      await tester.tap( find.text( '5' ).last );
      await tester.pumpAndSettle();
      await tapVisible( tester, dayMenus().last );
      await tester.tap( find.text( '12' ).last );
      await tester.pumpAndSettle();

      // Assert
      expect( cardMobx.closedDate, 5 );
      expect( cardMobx.dueDate, 12 );
      expect( find.text( '5' ), findsOneWidget );
      expect( find.text( '12' ), findsOneWidget );
    } );

    testWidgets( 'should link an account and use its currency for the limit', ( tester ) async {
      // Arrange
      seedAccounts();
      await pumpForm( tester );

      // Act
      await tapVisible( tester, accountMenu() );
      expect( find.text( 'name_main (BRL)' ), findsOneWidget );
      await tester.tap( find.text( 'name_usd (USD)' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( cardMobx.selectedAccount.id, 'usd' );
      expect( find.text( 'name_usd' ), findsOneWidget );
      expect( cardMobx.limitController.text, contains( '\$' ) );
    } );
  } );

  group( 'RegisterCreditCardWidget submit', () {
    testWidgets( 'should show the validation errors and not save when the fields are empty', ( tester ) async {
      // Arrange
      await pumpForm( tester );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      verifyNever( () => cardUseCase.createCard( any(), user: any( named: 'user' ) ) );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );

    testWidgets( 'should reject a zero limit', ( tester ) async {
      // Arrange
      await pumpForm( tester );
      await tester.enterText( textFields().first, 'Visa' );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      verifyNever( () => cardUseCase.createCard( any(), user: any( named: 'user' ) ) );
      await settleToasts( tester );
    } );

    testWidgets( 'should show the store failure when no account is linked', ( tester ) async {
      // Arrange
      await pumpForm( tester );
      await fillValidForm( tester );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      verifyNever( () => cardUseCase.createCard( any(), user: any( named: 'user' ) ) );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );

    testWidgets( 'should save the card in the linked account currency and call onSaved', ( tester ) async {
      // Arrange
      seedAccounts();
      when( () => cardUseCase.createCard( any(), user: any( named: 'user' ) ) ).thenAnswer( ( _ ) async => right( const CardEntity.empty() ) );
      when( () => cardUseCase.getCards() ).thenAnswer( ( _ ) async => right( [] ) );
      await pumpForm( tester );
      await tapVisible( tester, accountMenu() );
      await tester.tap( find.text( 'name_main (BRL)' ) );
      await tester.pumpAndSettle();
      await fillValidForm( tester );

      // Act
      await submit( tester );

      // Assert
      final created = verify( () => cardUseCase.createCard( captureAny(), user: any( named: 'user' ) ) ).captured.single as CardEntity;
      expect( created.name, 'Visa' );
      expect( created.accountId, 'main' );
      expect( created.coinAcronym, 'BRL' );
      expect( created.valueLimitInCents, 150000 );
      expect( savedCalls, 1 );
      expect( find.byIcon( Icons.check_circle_outline ), findsOneWidget );
      await settleToasts( tester );
    } );

    testWidgets( 'should not call onSaved when saving fails', ( tester ) async {
      // Arrange
      seedAccounts();
      when( () => cardUseCase.createCard( any(), user: any( named: 'user' ) ) )
          .thenAnswer( ( _ ) async => left( ServerFailure( 'toast.error.server' ) ) );
      await pumpForm( tester );
      await tapVisible( tester, accountMenu() );
      await tester.tap( find.text( 'name_main (BRL)' ) );
      await tester.pumpAndSettle();
      await fillValidForm( tester );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );
  } );
}
