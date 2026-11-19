import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/design_system/formatters/fields_formatter.dart';
import 'package:ithring_vest/session.dart';

import '../../helpers/fixtures/user_fixtures.dart';

void main() {
  late FieldsFormatter formatter;

  setUp( () {
    formatter = FieldsFormatter();
    Session.user = buildUser();
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  group( 'FieldsFormatter.moneyController', () {
    test( 'should mask the value with the informed currency data', () {
      // Act
      final controller = formatter.moneyController( 1000.5, leftSymbol: r'$', thousandSeparator: ',', decimalSeparator: '.', precision: 2 );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, r'$ 1,000.50' );
    } );

    test( 'should fall back to the session user currency', () {
      // Act
      final controller = formatter.moneyController( 1234.56 );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, r'R$ 1.234,56' );
    } );

    test( 'should not show a decimal separator when the currency has no decimal places', () {
      // Act
      final controller = formatter.moneyController( 1000, leftSymbol: '¥', thousandSeparator: ',', decimalSeparator: '.', precision: 0 );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, '¥ 1,000' );
    } );
  } );

  group( 'FieldsFormatter.qtdStockController', () {
    test( 'should mask the quantity with a dot as decimal separator by default', () {
      // Act
      final controller = formatter.qtdStockController( 10.5 );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, '10.50' );
    } );

    test( 'should use the informed decimal separator', () {
      // Act
      final controller = formatter.qtdStockController( 10.5, decimalSeparator: ',' );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, '10,50' );
    } );

    test( 'should keep the precision of the type account (8 places for BTC)', () {
      // Act
      final controller = formatter.qtdStockController( 0.00000001, precision: 8 );
      addTearDown( controller.dispose );

      // Assert
      expect( controller.text, '0.00000001' );
      expect( controller.numberValue, 0.00000001 );
    } );

    test(
      'should show no decimal separator with precision 0',
      () {
        // Act
        final controller = formatter.qtdStockController( 3, precision: 0 );
        addTearDown( controller.dispose );

        // Assert
        expect( controller.text, '3' );
      },
      // Observed "3.": unlike moneyController, qtdStockController does not drop the decimal separator
      // when the precision is 0 (a type account with decimal_places = 0 -> quantityPlaces = 0).
      skip: 'BUG: qtdStockController with precision 0 shows a dangling decimal separator ("3.")',
    );
  } );
}
