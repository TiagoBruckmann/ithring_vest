import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

void main() {
  const buy = InvestmentOperationEnum.buy;
  const sell = InvestmentOperationEnum.sell;

  /// R$ 1.000,00 invested in 10 units (average price R$ 100,00).
  const position = InvestmentPosition(amount: 100000, quantity: 10);

  InvestmentPosition? apply( InvestmentOperationEnum operation, { InvestmentPosition from = position, int value = 0, double quantity = 0, bool hasQuantity = true } ) {
    return InvestmentCalculator.apply(operation: operation, position: from, value: value, quantity: quantity, hasQuantity: hasQuantity);
  }

  group( 'InvestmentPosition', () {
    test( 'should compare by value', () {
      // Built at runtime (not const) so the constructor is covered.
      final amount = 100;

      // Act / Assert
      expect(InvestmentPosition(amount: amount, quantity: 1), const InvestmentPosition(amount: 100, quantity: 1));
      expect(InvestmentPosition(amount: amount, quantity: 1) == const InvestmentPosition(amount: 100, quantity: 2), isFalse);
    } );
  } );

  group( 'InvestmentCalculator.apply with quantity', () {
    test( 'should add the value and the quantity on a purchase', () {
      // Act
      final result = apply(buy, value: 55000, quantity: 5);

      // Assert
      expect(result, const InvestmentPosition(amount: 155000, quantity: 15));
    } );

    test( 'should add fractional crypto quantities without floating point errors', () {
      // Act
      final result = apply(buy, from: const InvestmentPosition(amount: 0, quantity: 0.1), value: 1, quantity: 0.2);

      // Assert
      // 0.1 + 0.2 is 0.30000000000000004 in double; the scaled sum is exact.
      expect(result?.quantity, 0.3);
    } );

    test( 'should keep the smallest BTC fraction', () {
      // Act
      final result = apply(buy, from: const InvestmentPosition(amount: 0, quantity: 0), value: 1, quantity: 0.00000001);

      // Assert
      expect(result?.quantity, 0.00000001);
    } );

    test( 'should refuse a purchase above the ceiling of the invested value', () {
      // Act / Assert
      expect(apply(buy, from: const InvestmentPosition(amount: CoinFormatter.maxAmountInCents, quantity: 1), value: 1, quantity: 1), isNull);
    } );

    test( 'should remove the cost at the average price on a partial sale', () {
      // Act
      final result = apply(sell, value: 999999, quantity: 4);

      // Assert
      // 4 of 10 units: 40% of R$ 1.000,00 leaves the invested value, whatever the sale value.
      expect(result, const InvestmentPosition(amount: 60000, quantity: 6));
    } );

    test( 'should round the cost half-even to the cent', () {
      // Act
      // R$ 1,00 in 3 units: one unit costs 33.33... cents, rounded to 33; then 0.5 rounds to the even 0.
      final third = apply(sell, from: const InvestmentPosition(amount: 100, quantity: 3), quantity: 1);
      final half = apply(sell, from: const InvestmentPosition(amount: 1, quantity: 2), quantity: 1);
      final oddHalf = apply(sell, from: const InvestmentPosition(amount: 3, quantity: 2), quantity: 1);

      // Assert
      expect(third, const InvestmentPosition(amount: 67, quantity: 2));
      expect(half, const InvestmentPosition(amount: 1, quantity: 1));
      expect(oddHalf, const InvestmentPosition(amount: 1, quantity: 1));
    } );

    test( 'should clear the invested value exactly when everything is sold', () {
      // Act
      final result = apply(sell, from: const InvestmentPosition(amount: 100, quantity: 3), quantity: 3);

      // Assert
      expect(result, const InvestmentPosition(amount: 0, quantity: 0));
    } );

    test( 'should refuse a sale above the quantity held', () {
      // Act / Assert
      expect(apply(sell, quantity: 10.00000001), isNull);
    } );

    test( 'should refuse a missing, negative or invalid quantity', () {
      // Act / Assert
      expect(apply(buy, value: 100), isNull);
      expect(apply(buy, value: 100, quantity: -1), isNull);
      expect(apply(buy, value: 100, quantity: double.nan), isNull);
      expect(apply(buy, from: const InvestmentPosition(amount: 0, quantity: double.infinity), value: 100, quantity: 1), isNull);
    } );
  } );

  group( 'InvestmentCalculator.apply without quantity', () {
    test( 'should add the value on a purchase and keep the quantity', () {
      // Act
      final result = apply(buy, value: 2500, hasQuantity: false);

      // Assert
      expect(result, const InvestmentPosition(amount: 102500, quantity: 10));
    } );

    test( 'should subtract the value on a redemption, up to the whole invested value', () {
      // Act / Assert
      expect(apply(sell, value: 40000, hasQuantity: false), const InvestmentPosition(amount: 60000, quantity: 10));
      expect(apply(sell, value: 100000, hasQuantity: false), const InvestmentPosition(amount: 0, quantity: 10));
    } );

    test( 'should refuse a redemption above the invested value or a purchase above the ceiling', () {
      // Act / Assert
      expect(apply(sell, value: 100001, hasQuantity: false), isNull);
      expect(apply(buy, from: const InvestmentPosition(amount: CoinFormatter.maxAmountInCents, quantity: 0), value: 1, hasQuantity: false), isNull);
    } );
  } );

  group( 'InvestmentCalculator.averagePrice', () {
    test( 'should divide the invested value by the quantity, half-even', () {
      // Act / Assert
      expect(InvestmentCalculator.averagePrice(position), 10000);
      expect(InvestmentCalculator.averagePrice(const InvestmentPosition(amount: 100, quantity: 3)), 33);
      expect(InvestmentCalculator.averagePrice(const InvestmentPosition(amount: 5, quantity: 2)), 2);
    } );

    test( 'should price one BTC from a fraction', () {
      // Act
      // R$ 500,00 paid for 0.001 BTC: R$ 500.000,00 per BTC.
      final price = InvestmentCalculator.averagePrice(const InvestmentPosition(amount: 50000, quantity: 0.001));

      // Assert
      expect(price, 50000000);
    } );

    test( 'should have no average price without quantity or above the ceiling', () {
      // Act / Assert
      expect(InvestmentCalculator.averagePrice(const InvestmentPosition(amount: 100, quantity: 0)), isNull);
      expect(InvestmentCalculator.averagePrice(const InvestmentPosition(amount: 100, quantity: double.nan)), isNull);
      expect(InvestmentCalculator.averagePrice(const InvestmentPosition(amount: CoinFormatter.maxAmountInCents, quantity: 0.00000001)), isNull);
    } );
  } );

  group( 'InvestmentCalculator.parseQuantity', () {
    test( 'should accept the comma or the dot as decimal separator', () {
      // Act / Assert
      expect(InvestmentCalculator.parseQuantity("10"), 10);
      expect(InvestmentCalculator.parseQuantity(" 0,5 "), 0.5);
      expect(InvestmentCalculator.parseQuantity("0.00000001"), 0.00000001);
    } );

    test( 'should refuse zero, negative, empty, text and more than 8 decimal places', () {
      // Act / Assert
      expect(InvestmentCalculator.parseQuantity("0"), isNull);
      expect(InvestmentCalculator.parseQuantity("0,000"), isNull);
      expect(InvestmentCalculator.parseQuantity("-1"), isNull);
      expect(InvestmentCalculator.parseQuantity(""), isNull);
      expect(InvestmentCalculator.parseQuantity("abc"), isNull);
      expect(InvestmentCalculator.parseQuantity("1.000,5"), isNull);
      expect(InvestmentCalculator.parseQuantity("0.000000001"), isNull);
    } );
  } );
}
