import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

import '../../helpers/fixtures/coin_fixtures.dart';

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
