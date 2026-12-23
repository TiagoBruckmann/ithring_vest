import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/account_quote_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  Future<void> pumpQuote( WidgetTester tester, AccountEntity account, QuoteSnapshot quotes ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: AccountQuoteWidget(account: account, quotes: quotes),
      ),
    );
  }

  final quotes = QuoteSnapshot(
    rates: [buildRate("USD", "BRL", "5.389")],
    cryptoPrices: [buildCryptoPrice("BTC", "BRL", "500000"), buildCryptoPrice("BTC", "USD", "95000")],
  );

  group( 'AccountQuoteWidget', () {
    testWidgets( 'should show nothing for an account in the user currency that is not crypto', ( tester ) async {
      // Arrange / Act
      await pumpQuote(tester, buildAccount(amount: 1000), quotes);

      // Assert
      expect(find.byType(LabelAmountRowWidget), findsNothing);
      expect(find.textContaining("1 "), findsNothing);
    } );

    testWidgets( 'should show the rate of an account in another currency', ( tester ) async {
      // Arrange / Act
      await pumpQuote(tester, buildAccount(coin: usd), quotes);

      // Assert
      expect(find.text("Cotação atual: "), findsOneWidget);
      expect(find.text("1 USD = R\$ 5,39"), findsOneWidget);
      expect(find.text("Preço atual: "), findsNothing);
    } );

    testWidgets( 'should show the rate as unavailable without a quotation', ( tester ) async {
      // Arrange / Act
      await pumpQuote(tester, buildAccount(coin: usd), const QuoteSnapshot.empty());

      // Assert
      expect(find.text("Cotação atual: "), findsOneWidget);
      expect(find.text("Indisponível"), findsOneWidget);
    } );

    testWidgets( 'should show the price of a crypto account in the user currency', ( tester ) async {
      // Arrange / Act
      await pumpQuote(tester, buildAccount().copyWith(cryptoTicker: "BTC", qtdStock: 0.5), quotes);

      // Assert
      expect(find.text("Preço atual: "), findsOneWidget);
      expect(find.text("1 BTC = R\$ 500.000,00"), findsOneWidget);
      expect(find.text("Cotação atual: "), findsNothing);
    } );

    testWidgets( 'should show the price in the account currency and the rate of a crypto account in another currency', ( tester ) async {
      // Arrange / Act
      await pumpQuote(tester, buildAccount(coin: usd).copyWith(cryptoTicker: "BTC", qtdStock: 1), quotes);

      // Assert
      expect(find.text("1 BTC = \$ 95,000.00"), findsOneWidget);
      expect(find.text("1 USD = R\$ 5,39"), findsOneWidget);
    } );

    testWidgets( 'should show the price as unavailable for a crypto without a price', ( tester ) async {
      // Arrange / Act: USDC is not quoted by the AwesomeAPI.
      await pumpQuote(tester, buildAccount().copyWith(cryptoTicker: "USDC", qtdStock: 10), quotes);

      // Assert
      expect(find.text("Preço atual: "), findsOneWidget);
      expect(find.text("Indisponível"), findsOneWidget);
    } );
  } );
}
