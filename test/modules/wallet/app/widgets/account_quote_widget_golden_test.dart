@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/account_quote_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  final quotes = QuoteSnapshot(
    rates: [buildRate("USD", "BRL", "5.389")],
    cryptoPrices: [buildCryptoPrice("BTC", "USD", "95000")],
  );

  for ( final mode in goldenModes ) {
    testWidgets( 'AccountQuoteWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          SizedBox(
            width: 260,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                AccountQuoteWidget( account: buildAccount(coin: usd).copyWith(cryptoTicker: "BTC", qtdStock: 1), quotes: quotes ),
                AccountQuoteWidget( account: buildAccount().copyWith(cryptoTicker: "ETH", qtdStock: 1), quotes: quotes ),
              ],
            ),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "account_quote_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
