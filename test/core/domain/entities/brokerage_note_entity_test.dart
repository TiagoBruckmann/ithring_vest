import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/brokerage_fixtures.dart';

void main() {
  group( 'BrokerageOperationEntity', () {
    test( 'should debit a purchase and credit a sale', () {
      expect(buildBrokerageOperation(grossAmount: 500).signedAmount, -500);
      expect(buildBrokerageOperation(operation: InvestmentOperationEnum.sell, grossAmount: 500).signedAmount, 500);
    } );

    test( 'should compare by value', () {
      expect(buildBrokerageOperation(), buildBrokerageOperation());
      expect(buildBrokerageOperation(), isNot(buildBrokerageOperation(isDayTrade: true)));
    } );
  } );

  group( 'BrokerageNoteEntity', () {
    test( 'should derive the fees from the totals', () {
      // Arrange: purchase of 3.000,00 and sale of 1.000,00, 0,50 of IRRF, 3,00 of fees.
      final note = buildBrokerageNote(
        operations: [
          buildBrokerageOperation(),
          buildBrokerageOperation(operation: InvestmentOperationEnum.sell, grossAmount: 100000),
        ],
        fees: 300,
        irrf: 50,
      );

      // Assert
      expect(note.netAmount, -300000 + 100000 - 300 - 50);
      expect(note.feesAmount, 300);
      expect(note.isBalanced, isTrue);
    } );

    test( 'should not be balanced with negative fees or without operations', () {
      expect(buildBrokerageNote(netAmount: 0).isBalanced, isFalse);
      expect(buildBrokerageNote(operations: const [], netAmount: 0).isBalanced, isFalse);
    } );

    test( 'should flag operations of markets that are not imported', () {
      expect(buildBrokerageNote().hasUnsupportedOperations, isFalse);
      expect(buildBrokerageNote(operations: [buildBrokerageOperation(market: BrokerageMarketEnum.unsupported)]).hasUnsupportedOperations, isTrue);
    } );

    test( 'should compare by value', () {
      expect(buildBrokerageNote(), buildBrokerageNote());
      expect(buildBrokerageNote(), isNot(buildBrokerageNote(number: "2")));
    } );
  } );

  group( 'BrokerageImportItem', () {
    test( 'should normalize the ticker and tell a new asset', () {
      final item = buildImportItem(ticker: " petr4 ");
      expect(item.normalizedTicker, "PETR4");
      expect(item.isNewAsset, isTrue);
      expect(item.copyWith(asset: buildAsset()).isNewAsset, isFalse);
    } );

    test( 'should copy keeping or clearing the values', () {
      // Arrange
      final type = buildInvestmentType(name: "default_type_account.fii");
      final item = buildImportItem().copyWith(asset: buildAsset());

      // Act
      final copy = item.copyWith(ticker: "TAEE11", type: type);
      final cleared = copy.copyWith(clearAsset: true);

      // Assert
      expect(copy.ticker, "TAEE11");
      expect(copy.type, type);
      expect(copy.asset, buildAsset());
      expect(cleared.asset, isNull);
      expect(cleared.ticker, "TAEE11");
      expect(cleared.operation, item.operation);
      expect(cleared, isNot(copy));
    } );
  } );

  group( 'BrokerageImportPlan and BrokerageImportBatch', () {
    test( 'should compare by value', () {
      final note = buildBrokerageNote();
      final items = <BrokerageImportItem>[buildImportItem()];

      expect(BrokerageImportPlan(note: note, items: items), BrokerageImportPlan(note: note, items: items));
      expect(
        BrokerageImportBatch(note: note, settlementAccount: buildAccount(), newAssets: const [], releases: const [], items: items, fees: const [1]),
        BrokerageImportBatch(note: note, settlementAccount: buildAccount(), newAssets: const [], releases: const [], items: items, fees: const [1]),
      );
    } );
  } );
}
