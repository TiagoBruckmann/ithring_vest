import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:ithring_vest/session.dart';

import '../../helpers/fixtures/coin_fixtures.dart';
import '../../helpers/fixtures/user_fixtures.dart';

void main() {
  late CoinFormatter formatter;

  setUp( () {
    formatter = CoinFormatter();
  } );

  String format( int value, CoinEntity coin ) {
    return formatter.intToCoin(value, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces);
  }

  int parse( String value, CoinEntity coin ) {
    return formatter.maskToInt(value, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator);
  }

  group( 'CoinFormatter edge cases', _additionalCoinFormatterTests );

  group( 'CoinFormatter.intToCoin', () {
    test( 'should format zero', () {
      expect(format(0, brl), "R\$ 0,00");
    } );

    test( 'should format large BRL values with the BRL separators', () {
      expect(format(99999999999, brl), "R\$ 999.999.999,99");
    } );

    test( 'should format USD with comma as thousand separator', () {
      expect(format(100050, usd), "\$ 1,000.50");
    } );

    test( 'should format JPY without decimal places', () {
      expect(format(100000, jpy), "¥ 1,000");
    } );
  } );

  group( 'CoinFormatter.maskToInt', () {
    test( 'should keep the stored int as value x 100 for every currency', () {
      expect(parse("R\$ 1.000,50", brl), 100050);
      expect(parse("\$ 1,000.50", usd), 100050);
      expect(parse("¥ 1,000", jpy), 100000);
    } );

    test( 'should round trip intToCoin -> maskToInt for each default currency', () {
      for ( final coin in [brl, usd, jpy] ) {
        final value = ( coin.decimalPlaces == 0 ) ? 123400 : 123456;
        expect(parse(format(value, coin), coin), value, reason: coin.acronym);
      }
    } );

    test( 'should not lose cents on values that are not exact in binary floating point', () {
      expect(formatter.maskToInt("R\$ 19,99"), 1999);
      expect(formatter.maskToInt("R\$ 0,29"), 29);
    } );

    test( 'should keep the BRL behavior when separators are not informed', () {
      expect(formatter.maskToInt("R\$ 1.234,56"), 123456);
    } );

    test( 'should ignore separator characters inside the currency symbol', () {
      expect(formatter.maskToInt("S/. 1.234,56", thousandSeparator: ".", decimalSeparator: ","), 123456);
    } );

    test( 'should return zero for empty or invalid values', () {
      expect(formatter.maskToInt(""), 0);
      expect(formatter.maskToInt("abc"), 0);
      expect(formatter.maskToDouble(""), 0.0);
    } );
  } );

  group( 'CoinFormatter.doubleToInt', () {
    test( 'should truncate beyond the second decimal place (current rule)', () {
      expect(formatter.doubleToInt(1.005), 100);
      expect(formatter.doubleToInt(19.999), 1999);
    } );

    test( 'should not lose cents because of floating point representation', () {
      expect(formatter.doubleToInt(19.99), 1999);
      expect(formatter.doubleToInt(0.1 + 0.2), 30);
    } );

    test( 'should keep negative values', () {
      expect(formatter.doubleToInt(-10.5), -1050);
    } );
  } );

  group( 'CoinFormatter.percentageMathOperation', () {
    test( 'should return the consumed percentage of the limit', () {
      expect(formatter.percentageMathOperation(200, 50), 25);
    } );

    test( 'should return zero when the limit is zero or negative', () {
      expect(formatter.percentageMathOperation(0, 50), 0);
      expect(formatter.percentageMathOperation(-10, 50), 0);
    } );
  } );
}

void _additionalCoinFormatterTests() {
  late CoinFormatter formatter;

  setUp( () {
    formatter = CoinFormatter();
  } );

  group( 'CoinFormatter.doubleToCoin', () {
    test( 'should format a double with the informed currency data', () {
      // Act
      final result = formatter.doubleToCoin( 1000.5, leftSymbol: usd.symbol, thousandSeparator: ',', decimalSeparator: '.', decimalPlaces: 2 );

      // Assert
      expect( result, '\$ 1,000.50' );
    } );

    test( 'should fall back to the session user currency when no currency data is informed', () {
      // Arrange
      Session.user = buildUser();
      addTearDown( () => Session.user = UserEntity.empty() );

      // Act
      final result = formatter.intToCoin( 123456 );

      // Assert
      expect( result, 'R\$ 1.234,56' );
    } );

    test( 'should format negative values', () {
      // Act
      final result = formatter.intToCoin( -1050, leftSymbol: 'R\$', thousandSeparator: '.', decimalSeparator: ',', decimalPlaces: 2 );

      // Assert
      expect( result, '-R\$ 10,50' );
    } );

    test( 'should keep the sign of negative values with thousands and without decimal places', () {
      // Act / Assert
      expect( formatter.intToCoin( -123456789, leftSymbol: 'R\$', thousandSeparator: '.', decimalSeparator: ',', decimalPlaces: 2 ), '-R\$ 1.234.567,89' );
      expect( formatter.doubleToCoin( -1000, leftSymbol: '¥', thousandSeparator: ',', decimalSeparator: '.', decimalPlaces: 0 ), '-¥ 1,000' );
    } );
  } );

  group( 'CoinFormatter.intToPercentage', () {
    test( 'should format the stored percentage with two decimal places', () {
      // Act / Assert
      expect( formatter.intToPercentage( 2550 ), '25.50%' );
    } );

    test( 'should format the stored percentage without decimal places when precision is zero', () {
      // Act / Assert
      expect( formatter.intToPercentage( 2500, precision: 0 ), '25%' );
    } );
  } );

  group( 'CoinFormatter.maskToDouble / stringToDouble', () {
    test( 'should parse the masked value with the currency separators', () {
      // Act / Assert
      expect( formatter.maskToDouble( '\$ 1,000.50', thousandSeparator: ',', decimalSeparator: '.' ), 1000.5 );
      expect( formatter.stringToDouble( 'R\$ 1.000,50', thousandSeparator: '.', decimalSeparator: ',' ), 1000.5 );
    } );

    test( 'should keep dots as decimal separator when there is no comma and no separator is informed', () {
      // Act / Assert
      expect( formatter.stringToDouble( '12.5' ), 12.5 );
    } );

    test( 'should ignore an empty thousand separator', () {
      // Act / Assert
      expect( formatter.maskToInt( '¥ 1000', thousandSeparator: '', decimalSeparator: '.' ), 100000 );
    } );
  } );

  group( 'CoinFormatter.maskToInt edge cases', () {
    test( 'should read the sign of a negative formatted value (round trip of intToCoin)', () {
      // Arrange
      final masked = formatter.intToCoin( -123456, leftSymbol: 'R\$', thousandSeparator: '.', decimalSeparator: ',', decimalPlaces: 2 );

      // Act / Assert
      expect( formatter.maskToInt( masked, thousandSeparator: '.', decimalSeparator: ',' ), -123456 );
      expect( formatter.maskToInt( '-\$ 1,000.50', thousandSeparator: ',', decimalSeparator: '.' ), -100050 );
      expect( formatter.maskToInt( '-R\$ 10,50' ), -1050 );
      expect( formatter.maskToDouble( '-R\$ 10,50' ), -10.5 );
    } );

    test( 'should return zero when the text has more than one decimal point', () {
      // Act / Assert
      expect( formatter.maskToInt( '1.2.3' ), 0 );
    } );

    test( 'should read a value with zero integer part as cents', () {
      // Act / Assert
      expect( formatter.maskToInt( '0.5', thousandSeparator: ',', decimalSeparator: '.' ), 50 );
    } );

    test(
      'should read a value without integer part (".5") as 50 cents',
      () {
        // Act / Assert
        expect( formatter.maskToInt( '.5', thousandSeparator: ',', decimalSeparator: '.' ), 50 );
      },
    );

    test( 'should still ignore a currency symbol that ends with a separator ("S/. 10.50")', () {
      // Act / Assert
      expect( formatter.maskToInt( 'S/. 10.50', thousandSeparator: ',', decimalSeparator: '.' ), 1050 );
      expect( formatter.maskToInt( r'$ ,50', thousandSeparator: '.', decimalSeparator: ',' ), 50 );
      expect( formatter.maskToInt( r'R$ ,5' ), 50 );
    } );

    test( 'should accept the ceiling 999.999.999.999,99 exactly', () {
      // Act / Assert
      expect( formatter.maskToInt( r'R$ 999.999.999.999,99', thousandSeparator: '.', decimalSeparator: ',' ), CoinFormatter.maxAmountInCents );
      expect( formatter.exceedsMaxAmount( r'R$ 999.999.999.999,99', thousandSeparator: '.', decimalSeparator: ',' ), isFalse );
    } );

    test( 'should throw instead of returning 0 or wrapping around above the ceiling', () {
      // Act / Assert
      expect( () => formatter.maskToInt( r'R$ 1.000.000.000.000,00', thousandSeparator: '.', decimalSeparator: ',' ), throwsFormatException );
      expect( () => formatter.maskToInt( '99999999999999999999,00' ), throwsFormatException );
      expect( () => formatter.maskToInt( '92233720368547758,07' ), throwsFormatException );
    } );

    test( 'should flag values above the ceiling with the currency separators', () {
      // Act / Assert
      expect( formatter.exceedsMaxAmount( r'$ 1,000,000,000,000.00', thousandSeparator: ',', decimalSeparator: '.' ), isTrue );
      expect( formatter.exceedsMaxAmount( r'$ 999,999,999,999.99', thousandSeparator: ',', decimalSeparator: '.' ), isFalse );
      expect( formatter.exceedsMaxAmount( '-1000000000000' ), isTrue );
      expect( formatter.exceedsMaxAmount( '000000000000001' ), isFalse );
    } );
  } );

  group( 'CoinFormatter.doubleToInt edge cases', () {
    test( 'should return zero for NaN and infinite values', () {
      // Act / Assert
      expect( formatter.doubleToInt( double.nan ), 0 );
      expect( formatter.doubleToInt( double.infinity ), 0 );
      expect( formatter.doubleToInt( double.negativeInfinity ), 0 );
    } );

    test( 'should throw above the ceiling, including values printed in exponent notation', () {
      // Act / Assert
      expect( formatter.doubleToInt( 999999999999.5 ), 99999999999950 );
      expect( () => formatter.doubleToInt( 1e15 ), throwsFormatException );
      expect( () => formatter.doubleToInt( 1e22 ), throwsFormatException );
    } );
  } );

  group( 'CoinFormatter.intToDouble', () {
    test( 'should divide by 100 by default', () {
      // Act / Assert
      expect( formatter.intToDouble( 1999 ), 19.99 );
    } );

    test( 'should use the informed divisor', () {
      // Act / Assert
      expect( formatter.intToDouble( 1000, divisor: 1000 ), 1.0 );
    } );

    test( 'should not divide when the divisor is zero or negative', () {
      // Act / Assert
      expect( formatter.intToDouble( 1999, divisor: 0 ), 1999.0 );
      expect( formatter.intToDouble( 1999, divisor: -1 ), 1999.0 );
    } );
  } );

  group( 'CoinFormatter.percentageToDouble', () {
    test( 'should convert the stored percentage to a fraction', () {
      // Act / Assert
      expect( formatter.percentageToDouble( 5000 ), 0.5 );
      expect( formatter.percentageToDouble( 0 ), 0.0 );
    } );
  } );

  group( 'CoinFormatter.percentageMathOperation edge cases', () {
    test( 'should always return a positive percentage', () {
      // Act / Assert
      expect( formatter.percentageMathOperation( 200, -50 ), 25 );
    } );

    test( 'should return zero when the spent value is NaN or infinite', () {
      // Act / Assert
      expect( formatter.percentageMathOperation( 100, double.nan ), 0 );
      expect( formatter.percentageMathOperation( 100, double.infinity ), 0 );
    } );
  } );
}
