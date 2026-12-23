import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/parsers/avenue_note_parser.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';

void main() {
  group( 'AvenueNoteParser.accepts', () {
    test( 'should accept only the Avenue confirmation with a trade row', () {
      expect(AvenueNoteParser.accepts(avenueBuyPage), isTrue);
      expect(AvenueNoteParser.accepts(avenueTermsPage), isFalse);
      expect(AvenueNoteParser.accepts(ricoNotePage), isFalse);
    } );
  } );

  group( 'AvenueNoteParser.parse', () {
    test( 'should read a purchase: the net amount is paid by the client', () {
      // Act
      final note = AvenueNoteParser.parse([avenueBuyPage, avenueTermsPage]).single;

      // Assert
      expect(note.brokerName, "Avenue Securities");
      expect(note.number, isEmpty);
      expect(note.coinAcronym, "USD");
      expect(note.tradeDate, DateTime(2026, 4, 17));
      expect(note.netAmount, -11910);
      expect(note.feesAmount, 250);
      expect(note.id, "avenue_20260417_IE00BZ043R46-buy-20.0-11660");

      final operation = note.operations.single;
      expect(operation.operation, InvestmentOperationEnum.buy);
      expect(operation.market, BrokerageMarketEnum.spot);
      expect(operation.ticker, "IE00BZ043R46");
      expect(operation.security, startsWith("IE00BZ043R46.GB Ishares III Plc"));
      expect(operation.quantity, 20);
      expect(operation.price, 583);
      expect(operation.grossAmount, 11660);
    } );

    test( 'should read a sale: the amounts in parentheses are credits', () {
      // Act
      final note = AvenueNoteParser.parse([avenueSellPage]).single;

      // Assert
      final operation = note.operations.single;
      expect(operation.operation, InvestmentOperationEnum.sell);
      expect(operation.quantity, 3);
      expect(operation.price, 4131);
      expect(operation.grossAmount, 12393);
      expect(note.netAmount, 11893);
      expect(note.feesAmount, 500);
    } );

    test( 'should read several trades and keep a symbol that is not an ISIN', () {
      // Arrange
      const page = '''
AVENUE SECURITIES LLC
AAPL Apple Inc C Buy 0.5 200 1/5/2026 1/7/2026 As Agent for Customer
Principal Amount \$1,100.00
Net Amount \$1,100.00
BRK.B Berkshire Hathaway C Sell -1 450.5 1/5/2026 1/7/2026 As Agent for Customer
Principal Amount (\$450.50)
Net Amount (\$450.50)
''';

      // Act
      final note = AvenueNoteParser.parse([page]).single;

      // Assert
      expect(note.operations.map((operation) => operation.ticker), ["AAPL", "BRK.B"]);
      expect(note.operations.first.quantity, 0.5);
      expect(note.operations.first.grossAmount, 110000);
      expect(note.operations.last.price, 45050);
      expect(note.netAmount, -110000 + 45050);
      expect(note.tradeDate, DateTime(2026, 1, 5));
    } );

    test( 'should not read a trade without its amounts', () {
      // Arrange
      const page = '''
AVENUE SECURITIES LLC
AAPL Apple Inc C Buy 1 200 1/5/2026 1/7/2026 As Agent for Customer
''';

      // Act / Assert
      expect(AvenueNoteParser.parse([page]), isEmpty);
      expect(AvenueNoteParser.parse([avenueTermsPage]), isEmpty);
    } );
  } );
}
