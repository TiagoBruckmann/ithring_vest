import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

void main() {
  group( 'InvestmentOperationEnum', () {
    test( 'should expose one flag per operation', () {
      // Act / Assert
      expect(InvestmentOperationEnum.buy.isBuy, isTrue);
      expect(InvestmentOperationEnum.buy.isSell, isFalse);
      expect(InvestmentOperationEnum.sell.isSell, isTrue);
      expect(InvestmentOperationEnum.sell.isBuy, isFalse);
    } );

    test( 'should read the persisted name', () {
      // Act / Assert
      for ( final operation in InvestmentOperationEnum.values ) {
        expect(InvestmentOperationEnum.fromName(operation.name), operation);
      }
    } );

    test( 'should refuse an unknown name (corrupted document)', () {
      // Act / Assert
      expect(() => InvestmentOperationEnum.fromName("swap"), throwsFormatException);
    } );
  } );
}
