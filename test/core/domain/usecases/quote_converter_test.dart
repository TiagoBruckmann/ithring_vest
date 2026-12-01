import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

void main() {
  BigInt scaled( String value ) => QuoteConverter.parseScaled(value) ?? BigInt.zero;

  group( 'QuoteConverter.parseScaled', () {
    test( 'should scale an integer text by 10^8', () {
      // Act
      final result = QuoteConverter.parseScaled("5");

      // Assert
      expect(result, BigInt.from(500000000));
    } );

    test( 'should scale a decimal text padding the fraction', () {
      // Act
      final result = QuoteConverter.parseScaled(" 5.389 ");

      // Assert
      expect(result, BigInt.from(538900000));
    } );

    test( 'should truncate the digits after the 8th decimal place', () {
      // Act
      final result = QuoteConverter.parseScaled("0.123456789");

      // Assert
      expect(result, BigInt.from(12345678));
    } );

    test( 'should keep exactly 8 decimal places', () {
      // Act
      final result = QuoteConverter.parseScaled("1.00000001");

      // Assert
      expect(result, BigInt.from(100000001));
    } );

    for ( final invalid in ["", "   ", "abc", "-5.2", "5,25", "5.", ".5", "1e5", "5.2.1"] ) {
      test( 'should return null when the text is "$invalid"', () {
        // Act
        final result = QuoteConverter.parseScaled(invalid);

        // Assert
        expect(result, isNull);
      } );
    }
  } );

  group( 'QuoteConverter.scaledFromNum', () {
    test( 'should scale an int', () {
      // Act
      final result = QuoteConverter.scaledFromNum(500000);

      // Assert
      expect(result, BigInt.from(500000) * QuoteConverter.scaleFactor);
    } );

    test( 'should scale a double rounding it to 8 places', () {
      // Act
      final result = QuoteConverter.scaledFromNum(5.3890);

      // Assert
      expect(result, BigInt.from(538900000));
    } );

    test( 'should scale zero', () {
      // Act
      final result = QuoteConverter.scaledFromNum(0);

      // Assert
      expect(result, BigInt.zero);
    } );

    for ( final invalid in [double.nan, double.infinity, double.negativeInfinity, -1.5] ) {
      test( 'should return null when the number is $invalid', () {
        // Act
        final result = QuoteConverter.scaledFromNum(invalid);

        // Assert
        expect(result, isNull);
      } );
    }
  } );

  group( 'QuoteConverter.convert', () {
    test( 'should convert the minor units by the rate', () {
      // Act ($ 100.00 x 5.25)
      final result = QuoteConverter.convert(10000, scaled("5.25"));

      // Assert
      expect(result, 52500);
    } );

    test( 'should round a tie half to even when the quotient is even (down)', () {
      // Act (1 x 2.5 = 2.5 -> 2)
      final result = QuoteConverter.convert(1, scaled("2.5"));

      // Assert
      expect(result, 2);
    } );

    test( 'should round a tie half to even when the quotient is odd (up)', () {
      // Act (1 x 3.5 = 3.5 -> 4)
      final result = QuoteConverter.convert(1, scaled("3.5"));

      // Assert
      expect(result, 4);
    } );

    test( 'should round above the half up and below the half down', () {
      // Act
      final up = QuoteConverter.convert(1, scaled("2.50000001"));
      final down = QuoteConverter.convert(1, scaled("2.49999999"));

      // Assert
      expect(up, 3);
      expect(down, 2);
    } );

    test( 'should convert a negative value keeping the sign and rounding half to even', () {
      // Act
      final tie = QuoteConverter.convert(-1, scaled("2.5"));
      final regular = QuoteConverter.convert(-10000, scaled("5.25"));

      // Assert
      expect(tie, -2);
      expect(regular, -52500);
    } );

    test( 'should convert zero to zero', () {
      // Act
      final result = QuoteConverter.convert(0, scaled("5.25"));

      // Assert
      expect(result, 0);
    } );

    test( 'should return the ceiling itself with rate 1', () {
      // Act
      final result = QuoteConverter.convert(CoinFormatter.maxAmountInCents, scaled("1"));

      // Assert
      expect(result, CoinFormatter.maxAmountInCents);
    } );

    test( 'should return null when the result is above the ceiling', () {
      // Act
      final positive = QuoteConverter.convert(CoinFormatter.maxAmountInCents, scaled("1.00000001"));
      final negative = QuoteConverter.convert(-CoinFormatter.maxAmountInCents, scaled("2"));

      // Assert
      expect(positive, isNull);
      expect(negative, isNull);
    } );
  } );

  group( 'QuoteConverter.marketValue', () {
    test( 'should value a fractional BTC quantity', () {
      // Act (0.5 BTC x R$ 500,000.00)
      final result = QuoteConverter.marketValue(0.5, scaled("500000"));

      // Assert
      expect(result, 25000000);
    } );

    test( 'should value the smallest BTC fraction', () {
      // Act (0.00000001 x 500,000.00 = 0.005 -> tie, 0 is even)
      final result = QuoteConverter.marketValue(0.00000001, scaled("500000"));

      // Assert
      expect(result, 0);
    } );

    test( 'should round half to even when the quotient is odd', () {
      // Act (0.00000003 x 500,000.00 = 0.015 -> 0.02)
      final result = QuoteConverter.marketValue(0.00000003, scaled("500000"));

      // Assert
      expect(result, 2);
    } );

    test( 'should return null when the quantity is invalid', () {
      // Act
      final negative = QuoteConverter.marketValue(-1, scaled("500000"));
      final nan = QuoteConverter.marketValue(double.nan, scaled("500000"));

      // Assert
      expect(negative, isNull);
      expect(nan, isNull);
    } );

    test( 'should return null when the result is above the ceiling', () {
      // Act
      final result = QuoteConverter.marketValue(10000000, scaled("1000000"));

      // Assert
      expect(result, isNull);
    } );
  } );

  group( 'QuoteConverter.divideHalfEven', () {
    test( 'should divide exactly', () {
      // Act
      final result = QuoteConverter.divideHalfEven(BigInt.from(10), BigInt.from(2));

      // Assert
      expect(result, BigInt.from(5));
    } );

    test( 'should round ties to the even neighbour for every sign combination', () {
      // Act / Assert
      expect(QuoteConverter.divideHalfEven(BigInt.from(5), BigInt.from(2)), BigInt.from(2));
      expect(QuoteConverter.divideHalfEven(BigInt.from(7), BigInt.from(2)), BigInt.from(4));
      expect(QuoteConverter.divideHalfEven(BigInt.from(-5), BigInt.from(2)), BigInt.from(-2));
      expect(QuoteConverter.divideHalfEven(BigInt.from(5), BigInt.from(-2)), BigInt.from(-2));
      expect(QuoteConverter.divideHalfEven(BigInt.from(-7), BigInt.from(-2)), BigInt.from(4));
      expect(QuoteConverter.divideHalfEven(BigInt.from(-7), BigInt.from(2)), BigInt.from(-4));
    } );

    test( 'should round to the nearest when it is not a tie', () {
      // Act / Assert
      expect(QuoteConverter.divideHalfEven(BigInt.from(8), BigInt.from(3)), BigInt.from(3));
      expect(QuoteConverter.divideHalfEven(BigInt.from(7), BigInt.from(3)), BigInt.from(2));
      expect(QuoteConverter.divideHalfEven(BigInt.from(-8), BigInt.from(3)), BigInt.from(-3));
    } );

    test( 'should return zero for a zero dividend with a negative divisor', () {
      // Act
      final result = QuoteConverter.divideHalfEven(BigInt.zero, BigInt.from(-3));

      // Assert
      expect(result, BigInt.zero);
    } );
  } );

  group( 'QuoteConverter.invertRate', () {
    BigInt scaled( String value ) => QuoteConverter.parseScaled(value) ?? BigInt.zero;

    test( 'should return 1 / rate at the same scale', () {
      // Act / Assert
      expect(QuoteConverter.invertRate(scaled("5")), scaled("0.2"));
      expect(QuoteConverter.invertRate(scaled("0.2")), scaled("5"));
      expect(QuoteConverter.invertRate(scaled("1")), scaled("1"));
    } );

    test( 'should round the 8th decimal place half to even', () {
      // Act / Assert
      // 1 / 3 = 0.333333333... -> 0.33333333 (below the half, down)
      expect(QuoteConverter.invertRate(scaled("3")), scaled("0.33333333"));
      // 1 / 6 = 0.1666666666... -> 0.16666667 (above the half, up)
      expect(QuoteConverter.invertRate(scaled("6")), scaled("0.16666667"));
      // 1 / 1.6 = 0.625 exactly; 1 / 32 = 0.03125 exactly
      expect(QuoteConverter.invertRate(scaled("1.6")), scaled("0.625"));
      expect(QuoteConverter.invertRate(scaled("32")), scaled("0.03125"));
      // 1 / 400000000 = 0.0000000025 -> 0.25 of the last place, rounds to zero -> null
      expect(QuoteConverter.invertRate(scaled("400000000")), isNull);
      // 1 / 133333333.33333333 ~ 0.0000000075 -> 0.00000001
      expect(QuoteConverter.invertRate(scaled("133333333.33333333")), scaled("0.00000001"));
    } );

    test( 'should invert the rate of an expensive asset with the remaining precision', () {
      // Act / Assert
      // 1 BRL in BTC at R$ 370.891,00 = 0.0000026962...
      expect(QuoteConverter.invertRate(scaled("370891")), scaled("0.00000270"));
    } );

    for ( final invalid in ["0", "-1"] ) {
      test( 'should return null when the rate is $invalid', () {
        // Act / Assert
        expect(QuoteConverter.invertRate(BigInt.parse(invalid)), isNull);
      } );
    }

    test( 'should return null when the inverse rounds to zero', () {
      // Act / Assert
      expect(QuoteConverter.invertRate(scaled("300000000000")), isNull);
    } );
  } );
}
