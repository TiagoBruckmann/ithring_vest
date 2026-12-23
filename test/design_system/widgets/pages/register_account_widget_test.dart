import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';
import 'package:ithring_vest/design_system/widgets/status_switch_tile_widget.dart';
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

const checkingType = TypeAccountEntity(
  id: 'checking',
  name: 'default_type_account.checking_account',
  decimalPlaces: 2,
  icon: IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons', color: 0xFF336699 ),
);

const fixedIncomeType = TypeAccountEntity(
  id: 'cdi',
  name: 'default_type_account.cdi',
  decimalPlaces: 2,
  isInvestmentAccount: true,
  hasRate: true,
);

const investmentType = TypeAccountEntity(
  id: 'investment',
  name: 'default_type_account.stock',
  decimalPlaces: 8,
  isInvestmentAccount: true,
  hasQtdStock: true,
);

void main() {
  late MockAccountUseCase accountUseCase;
  late MockTypeAccountUseCase typeAccountUseCase;
  late MockCoinUseCase coinUseCase;
  late AccountMobx accountMobx;
  late int savedCalls;

  final mainAccount = buildAccount( id: 'main', amount: 10000, isDefault: true );

  setUpAll( () {
    registerFallbackValue( buildAccount() );
    registerFallbackValue( buildUser() );
  } );

  setUp( () {
    Session.user = buildUser();
    savedCalls = 0;
    accountUseCase = MockAccountUseCase();
    typeAccountUseCase = MockTypeAccountUseCase();
    coinUseCase = MockCoinUseCase();
    accountMobx = AccountMobx( accountUseCase, typeAccountUseCase, coinUseCase, const AccountAggregator(), buildQuoteMobx() );
    getIt.registerSingleton<AccountMobx>( accountMobx );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  void seedStore( { List<TypeAccountEntity> types = const [checkingType, investmentType] } ) {
    runInAction( () {
      accountMobx.typeAccountList.addAll( types );
      accountMobx.coins.addAll( [brl, usd] );
      accountMobx.accountList.add( mainAccount );
    } );
  }

  Future<void> pumpForm( WidgetTester tester, { bool isRegister = false } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: RegisterAccountWidget( isRegister: isRegister, onSaved: () => savedCalls++ ),
      ),
    );
  }

  Finder fatherMenu() => find.byType( PopupMenuButton<AccountEntity> );
  Finder coinMenu() => find.byType( PopupMenuButton<CoinEntity> );
  Finder textFields() => find.byType( TextFormField );

  String buttonText( WidgetTester tester ) => tester.widget<DefaultButton>( find.byType( DefaultButton ) ).text;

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

  group( 'RegisterAccountWidget layout', () {
    testWidgets( 'should show the register header and hide the father account when registering the user', ( tester ) async {
      // Arrange
      seedStore();

      // Act
      await pumpForm( tester, isRegister: true );

      // Assert
      expect( find.byType( RegisterHeaderWidget ), findsOneWidget );
      expect( fatherMenu(), findsNothing );
      expect( buttonText( tester ), 'shared.btn_continue' );
    } );

    testWidgets( 'should show the father account, coin and type account fields when creating in the wallet', ( tester ) async {
      // Arrange
      seedStore();

      // Act
      await pumpForm( tester );

      // Assert
      expect( find.byType( RegisterHeaderWidget ), findsNothing );
      expect( fatherMenu(), findsOneWidget );
      expect( coinMenu(), findsOneWidget );
      expect( find.byType( GridView ), findsOneWidget );
      expect( find.textContaining( 'BRL - ' ), findsOneWidget );
      expect( textFields(), findsNWidgets( 2 ) );
      expect( buttonText( tester ), 'pages.wallet.accounts.register_account' );
    } );

    testWidgets( 'should not render the type account grid when there are no types', ( tester ) async {
      // Arrange
      seedStore( types: [] );

      // Act
      await pumpForm( tester );

      // Assert
      expect( find.byType( GridView ), findsNothing );
    } );

    testWidgets( 'should hide father and type account and lock the currency when updating', ( tester ) async {
      // Arrange
      seedStore();
      runInAction( () => accountMobx.isUpdating = true );

      // Act
      await pumpForm( tester );

      // Assert
      expect( fatherMenu(), findsNothing );
      expect( find.byType( GridView ), findsNothing );
      expect( tester.widget<PopupMenuButton<CoinEntity>>( coinMenu() ).enabled, isFalse );
      expect( tester.widget<TextFormField>( textFields().first ).enabled, isFalse );
      expect( buttonText( tester ), 'pages.wallet.accounts.upd_account' );
    } );

    testWidgets( 'should not show the account status when creating an account', ( tester ) async {
      // Arrange
      seedStore();

      // Act
      await pumpForm( tester );

      // Assert
      expect( find.byType( StatusSwitchTileWidget ), findsNothing );
    } );

    testWidgets( 'should show the active status when updating and deactivate the account with the switch', ( tester ) async {
      // Arrange
      seedStore();
      runInAction( () => accountMobx.isUpdating = true );
      await pumpForm( tester );

      // Assert
      expect( find.text( 'Status da conta' ), findsOneWidget );
      expect( find.text( 'Conta ativa' ), findsOneWidget );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isTrue );

      // Act
      await tapVisible( tester, find.byType( Switch ) );

      // Assert
      expect( accountMobx.isBlocked, isTrue );
      expect( find.text( 'Conta inativa' ), findsOneWidget );
      expect( tester.widget<Switch>( find.byType( Switch ) ).value, isFalse );
    } );

    testWidgets( 'should reactivate an inactive account with the switch', ( tester ) async {
      // Arrange
      seedStore();
      runInAction( () {
        accountMobx.isUpdating = true;
        accountMobx.isBlocked = true;
      } );
      await pumpForm( tester );

      // Act
      await tapVisible( tester, find.byType( Switch ) );

      // Assert
      expect( accountMobx.isBlocked, isFalse );
      expect( find.text( 'Conta ativa' ), findsOneWidget );
    } );
  } );

  group( 'RegisterAccountWidget interactions', () {
    testWidgets( 'should select a father account and go back to an independent account', ( tester ) async {
      // Arrange
      seedStore();
      await pumpForm( tester );

      // Act: choose the main account as father
      await tapVisible( tester, fatherMenu() );
      await tester.tap( find.text( 'name_main' ).last );
      await tester.pumpAndSettle();

      // Assert
      expect( accountMobx.fatherAccount.id, 'main' );

      // Act: choose "none"
      await tapVisible( tester, fatherMenu() );
      await tester.tap( find.byIcon( Icons.do_not_disturb_alt_outlined ).last );
      await tester.pumpAndSettle();

      // Assert
      expect( accountMobx.fatherAccount.id, isEmpty );
    } );

    testWidgets( 'should change the currency of the new account', ( tester ) async {
      // Arrange
      seedStore();
      await pumpForm( tester );

      // Act
      await tapVisible( tester, coinMenu() );
      await tester.tap( find.textContaining( 'USD - ' ).last );
      await tester.pumpAndSettle();

      // Assert
      expect( accountMobx.defaultCoin.acronym, 'USD' );
      expect( find.textContaining( 'USD - ' ), findsOneWidget );
    } );

    testWidgets( 'should select a type account and show the quantity field for investments', ( tester ) async {
      // Arrange
      seedStore();
      await pumpForm( tester );

      // Act
      await tapVisible( tester, find.text( 'Ações' ) );

      // Assert
      expect( accountMobx.typeAccountList.last.isSelected, isTrue );
      expect( find.byIcon( Icons.check ), findsOneWidget );
      expect( textFields(), findsNWidgets( 3 ) );

      // Act: another type replaces the selection
      await tapVisible( tester, find.text( 'Conta Corrente' ) );

      // Assert
      expect( accountMobx.typeAccountList.first.isSelected, isTrue );
      expect( accountMobx.typeAccountList.last.isSelected, isFalse );
      expect( textFields(), findsNWidgets( 2 ) );
    } );
  } );

  group( 'RegisterAccountWidget rate', () {
    testWidgets( 'should show the rate field only for types with rate', ( tester ) async {
      // Arrange
      seedStore( types: [checkingType, fixedIncomeType] );
      await pumpForm( tester );

      // Act
      await tapVisible( tester, find.text( 'CDI' ) );

      // Assert
      expect( accountMobx.account.hasRate, isTrue );
      expect( textFields(), findsNWidgets( 3 ) );
      expect( tester.widget<TextField>( find.byType( TextField ).last ).controller, accountMobx.rateController );
    } );
  } );

  group( 'RegisterAccountWidget submit', () {
    testWidgets( 'should show the validation errors and not save when the name is invalid', ( tester ) async {
      // Arrange
      seedStore();
      await pumpForm( tester );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      verifyNever( () => accountUseCase.createUserAccount( any(), user: any( named: 'user' ) ) );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );

    testWidgets( 'should show the store failure when no type account is selected', ( tester ) async {
      // Arrange
      seedStore();
      await pumpForm( tester );
      await tester.enterText( textFields().first, 'Nubank' );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      verifyNever( () => accountUseCase.createUserAccount( any(), user: any( named: 'user' ) ) );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );

    testWidgets( 'should save the account and call onSaved when the form is valid', ( tester ) async {
      // Arrange
      seedStore();
      when( () => accountUseCase.createUserAccount( any(), user: any( named: 'user' ) ) ).thenAnswer( ( _ ) async => right( mainAccount ) );
      when( () => accountUseCase.getUserAccounts() ).thenAnswer( ( _ ) async => right( [mainAccount] ) );
      await pumpForm( tester );
      await tester.enterText( textFields().first, 'Nubank' );
      await tapVisible( tester, find.text( 'Conta Corrente' ) );

      // Act
      await submit( tester );

      // Assert
      final created = verify( () => accountUseCase.createUserAccount( captureAny(), user: any( named: 'user' ) ) ).captured.single as AccountEntity;
      expect( created.name, 'Nubank' );
      expect( created.coinAcronym, 'BRL' );
      expect( created.isDefault, isFalse );
      expect( savedCalls, 1 );
      expect( find.byIcon( Icons.check_circle_outline ), findsOneWidget );
      await settleToasts( tester );
    } );

    testWidgets( 'should create the default account when registering the user', ( tester ) async {
      // Arrange
      seedStore();
      when( () => accountUseCase.createUserAccount( any(), user: any( named: 'user' ) ) ).thenAnswer( ( _ ) async => right( mainAccount ) );
      when( () => accountUseCase.getUserAccounts() ).thenAnswer( ( _ ) async => right( [mainAccount] ) );
      await pumpForm( tester, isRegister: true );
      await tester.enterText( textFields().first, 'Nubank' );
      await tapVisible( tester, find.text( 'Conta Corrente' ) );

      // Act
      await submit( tester );

      // Assert
      final created = verify( () => accountUseCase.createUserAccount( captureAny(), user: any( named: 'user' ) ) ).captured.single as AccountEntity;
      expect( created.isDefault, isTrue );
      expect( savedCalls, 1 );
      await settleToasts( tester );
    } );

    testWidgets( 'should not call onSaved when saving fails', ( tester ) async {
      // Arrange
      seedStore();
      when( () => accountUseCase.createUserAccount( any(), user: any( named: 'user' ) ) )
          .thenAnswer( ( _ ) async => left( ServerFailure( 'toast.error.server' ) ) );
      await pumpForm( tester );
      await tester.enterText( textFields().first, 'Nubank' );
      await tapVisible( tester, find.text( 'Conta Corrente' ) );

      // Act
      await submit( tester );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      expect( savedCalls, 0 );
      await settleToasts( tester );
    } );
  } );
}
