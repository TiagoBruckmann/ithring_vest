@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/quote_helpers.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late AccountMobx accountMobx;

  setUp( () {
    Session.user = buildUser();
    accountMobx = AccountMobx( MockAccountUseCase(), MockTypeAccountUseCase(), MockCoinUseCase(), const AccountAggregator(), buildQuoteMobx() );
    getIt.registerSingleton<AccountMobx>( accountMobx );
    runInAction( () {
      accountMobx.typeAccountList.addAll( const [
        TypeAccountEntity(
          id: 'checking',
          name: 'default_type_account.checking_account',
          decimalPlaces: 2,
          isSelected: true,
          icon: IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons' ),
        ),
        TypeAccountEntity( id: 'savings', name: 'default_type_account.savings', decimalPlaces: 2 ),
        TypeAccountEntity( id: 'stock', name: 'default_type_account.stock', decimalPlaces: 2, isInvestmentAccount: true ),
      ] );
      accountMobx.coins.addAll( [brl, usd] );
      accountMobx.accountList.add( buildAccount( id: 'main', amount: 10000, isDefault: true ) );
    } );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'RegisterAccountWidget in the wallet should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, const Scaffold( body: Padding( padding: EdgeInsets.all( 16 ), child: RegisterAccountWidget() ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/register_account_widget_${entry.key}.png' ) );
    } );

    testWidgets( 'RegisterAccountWidget in the register should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        const Scaffold( body: Padding( padding: EdgeInsets.all( 16 ), child: RegisterAccountWidget( isRegister: true ) ) ),
        themeMode: entry.value,
      );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/register_account_widget_register_${entry.key}.png' ) );
    } );
  }
}
