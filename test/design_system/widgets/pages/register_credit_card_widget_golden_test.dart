@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/quote_helpers.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late CardMobx cardMobx;

  setUp( () {
    Session.user = buildUser();
    final accountMobx = AccountMobx( MockAccountUseCase(), MockTypeAccountUseCase(), MockCoinUseCase(), const AccountAggregator(), buildQuoteMobx() );
    cardMobx = CardMobx( MockCardUseCase(), accountMobx );
    getIt.registerSingleton<CardMobx>( cardMobx );
    final account = buildAccount( id: 'main', amount: 10000, isDefault: true );
    runInAction( () {
      accountMobx.accountList.add( account );
      cardMobx.selectAccount( account );
      cardMobx.nameController.text = 'Visa';
      cardMobx.limitController.updateValue( 1500 );
    } );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'RegisterCreditCardWidget in the wallet should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, const Scaffold( body: Padding( padding: EdgeInsets.all( 16 ), child: RegisterCreditCardWidget() ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/register_credit_card_widget_${entry.key}.png' ) );
    } );

    testWidgets( 'RegisterCreditCardWidget updating a card should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      runInAction( () => cardMobx.isUpdating = true );
      await pumpApp( tester, const Scaffold( body: Padding( padding: EdgeInsets.all( 16 ), child: RegisterCreditCardWidget() ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/register_credit_card_widget_update_${entry.key}.png' ) );
    } );

    testWidgets( 'RegisterCreditCardWidget in the register should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        const Scaffold( body: Padding( padding: EdgeInsets.all( 16 ), child: RegisterCreditCardWidget( isRegister: true ) ) ),
        themeMode: entry.value,
      );

      // Assert
      await expectLater( find.byType( MaterialApp ), matchesGoldenFile( 'goldens/register_credit_card_widget_register_${entry.key}.png' ) );
    } );
  }
}
