import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_calculator.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';

void main() {
  group( 'BrokerageNoteCalculator.allocateFees', () {
    test( 'should split the fees by the gross value, with the remainder on the largest operation', () {
      // Arrange: 1,00 among three equal operations = 0,33 each, the extra cent on the first largest.
      final operations = List.generate(3, ( _ ) => buildBrokerageOperation(grossAmount: 100000));

      // Act
      final fees = BrokerageNoteCalculator.allocateFees(operations, 100);

      // Assert
      expect(fees, [34, 33, 33]);
      expect(fees.reduce((a, b) => a + b), 100);
    } );

    test( 'should give the remainder to the largest operation', () {
      // Arrange: 0,75 of fees on 2.015,02 and 3.386,50.
      final operations = [
        buildBrokerageOperation(grossAmount: 201502),
        buildBrokerageOperation(grossAmount: 338650),
      ];

      // Act
      final fees = BrokerageNoteCalculator.allocateFees(operations, 161);

      // Assert: 60,07... -> 60 and 100,93... -> 101.
      expect(fees, [60, 101]);
    } );

    test( 'should return zeros without fees or gross value and nothing without operations', () {
      expect(BrokerageNoteCalculator.allocateFees([buildBrokerageOperation()], 0), [0]);
      expect(BrokerageNoteCalculator.allocateFees([buildBrokerageOperation(grossAmount: 0)], 50), [0]);
      expect(BrokerageNoteCalculator.allocateFees(const [], 50), isEmpty);
    } );
  } );

  group( 'BrokerageNoteCalculator.operationAmount', () {
    test( 'should add the fee to a purchase and subtract it from a sale', () {
      expect(BrokerageNoteCalculator.operationAmount(buildBrokerageOperation(grossAmount: 1000), 10), 1010);
      expect(BrokerageNoteCalculator.operationAmount(buildBrokerageOperation(operation: InvestmentOperationEnum.sell, grossAmount: 1000), 10), 990);
    } );
  } );

  group( 'BrokerageNoteCalculator.applyOrder', () {
    test( 'should apply the purchases before the sales, keeping the note order otherwise', () {
      // Arrange
      final sale = buildImportItem(operation: buildBrokerageOperation(operation: InvestmentOperationEnum.sell));
      final purchase = buildImportItem();

      // Act / Assert
      expect(BrokerageNoteCalculator.applyOrder([sale, purchase, sale, purchase]), [1, 3, 0, 2]);
    } );
  } );

  group( 'BrokerageNoteCalculator.suggestType', () {
    test( 'should suggest the type by the B3 suffix of the ticker', () {
      expect(BrokerageNoteCalculator.suggestType("petr4", coinAcronym: "BRL"), BrokerageNoteCalculator.stockType);
      expect(BrokerageNoteCalculator.suggestType("PETR4F", coinAcronym: "BRL"), BrokerageNoteCalculator.stockType);
      expect(BrokerageNoteCalculator.suggestType("TAEE11", coinAcronym: "BRL"), BrokerageNoteCalculator.fiiType);
      expect(BrokerageNoteCalculator.suggestType("AAPL34", coinAcronym: "BRL"), BrokerageNoteCalculator.bdrType);
      expect(BrokerageNoteCalculator.suggestType("BIVB39", coinAcronym: "BRL"), BrokerageNoteCalculator.bdrType);
    } );

    test( 'should not suggest a type for an unknown suffix or a ticker outside the B3 pattern', () {
      expect(BrokerageNoteCalculator.suggestType("ABCD1", coinAcronym: "BRL"), isNull);
      expect(BrokerageNoteCalculator.suggestType("PETRL400", coinAcronym: "BRL"), isNull);
      expect(BrokerageNoteCalculator.suggestType("", coinAcronym: "BRL"), isNull);
    } );

    test( 'should suggest an international asset outside the BRL notes', () {
      expect(BrokerageNoteCalculator.suggestType("AAPL", coinAcronym: "USD"), BrokerageNoteCalculator.internationalType);
    } );
  } );
}
