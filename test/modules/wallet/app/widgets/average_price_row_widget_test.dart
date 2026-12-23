import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/average_price_row_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpRow( WidgetTester tester, AccountEntity asset ) {
    // Built at runtime (not const) so the constructor is covered.
    return pumpApp(tester, Scaffold(body: AveragePriceRowWidget(key: UniqueKey(), asset: asset)));
  }

  group( 'AveragePriceRowWidget', () {
    testWidgets( 'should show the invested value divided by the quantity, half-even', ( tester ) async {
      // Act: R$ 1.000,50 / 3 = R$ 333,50.
      await pumpRow(tester, sampleAccount(amount: 100050, isInvestmentAccount: true, qtdStock: 3, hasQtdStock: true));

      // Assert
      expect(find.text("Preço médio"), findsOneWidget);
      expect(find.text("R\$ 333,50"), findsOneWidget);
    } );

    testWidgets( 'should use the currency of the asset', ( tester ) async {
      // Act: USD 500,00 / 2.
      await pumpRow(tester, sampleAccount(amount: 50000, coin: usd, isInvestmentAccount: true, qtdStock: 2, hasQtdStock: true));

      // Assert
      expect(find.text("\$ 250.00"), findsOneWidget);
    } );

    testWidgets( 'should show nothing without quantity', ( tester ) async {
      // Act
      await pumpRow(tester, sampleAccount(amount: 50000, isInvestmentAccount: true, hasQtdStock: true));

      // Assert
      expect(find.byType(LabelAmountRowWidget), findsNothing);
    } );
  } );
}
