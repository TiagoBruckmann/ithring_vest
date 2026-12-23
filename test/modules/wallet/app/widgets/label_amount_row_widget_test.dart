import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Widget narrow( Widget child ) => Scaffold(
    body: Center(
      child: SizedBox( width: 214, child: child ),
    ),
  );

  group( 'LabelAmountRowWidget', () {
    testWidgets( 'should show the label and the amount', ( tester ) async {
      // Arrange / Act
      await pumpApp( tester, narrow( const LabelAmountRowWidget( label: 'Inter', amount: r'R$ 250,00' ) ) );

      // Assert
      expect( find.text( 'Inter' ), findsOneWidget );
      expect( find.text( r'R$ 250,00' ), findsOneWidget );
    } );

    testWidgets( 'should not overflow with the ceiling amount and a long label in a narrow tile', ( tester ) async {
      // Arrange / Act: the wallet tile is 214 dp wide on a phone; this used to overflow by 33 px.
      await pumpApp(
        tester,
        narrow(
          const LabelAmountRowWidget(
            label: 'Conta de investimentos de longo prazo',
            amount: r'R$ 999.999.999.999,99',
          ),
        ),
      );

      // Assert: no overflow error and the amount is fully rendered (scaled, not cut)
      expect( tester.takeException(), isNull );
      final amount = tester.widget<Text>( find.text( r'R$ 999.999.999.999,99' ) );
      expect( amount.overflow, isNull );
      final label = tester.widget<Text>( find.text( 'Conta de investimentos de longo prazo' ) );
      expect( label.overflow, TextOverflow.ellipsis );
    } );

    testWidgets( 'should apply the informed styles', ( tester ) async {
      // Arrange / Act
      const labelStyle = TextStyle( fontSize: 12 );
      const amountStyle = TextStyle( fontSize: 18 );
      await pumpApp(
        tester,
        narrow( const LabelAmountRowWidget( label: 'a', amount: 'b', labelStyle: labelStyle, amountStyle: amountStyle ) ),
      );

      // Assert
      expect( tester.widget<Text>( find.text( 'a' ) ).style, labelStyle );
      expect( tester.widget<Text>( find.text( 'b' ) ).style, amountStyle );
    } );
  } );
}
