import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/parsers/sinacor_note_parser.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';

void main() {
  group( 'SinacorNoteParser.accepts', () {
    test( 'should accept the "nota de negociação" and the "nota de corretagem"', () {
      expect(SinacorNoteParser.accepts(ricoNotePage), isTrue);
      expect(SinacorNoteParser.accepts(nubankFirstPage), isTrue);
      expect(SinacorNoteParser.accepts(avenueBuyPage), isFalse);
    } );
  } );

  group( 'SinacorNoteParser.parse', () {
    test( 'should read the Rico note, whose operation comes before the header', () {
      // Act
      final notes = SinacorNoteParser.parse([ricoNotePage]);

      // Assert
      expect(notes, hasLength(1));
      final note = notes.single;
      expect(note.id, "13434335000160_138771925");
      expect(note.brokerName, "Rico");
      expect(note.number, "138771925");
      expect(note.tradeDate, DateTime(2026, 6, 22));
      expect(note.coinAcronym, "BRL");
      expect(note.netAmount, -11652);
      expect(note.irrfAmount, 0);
      expect(note.feesAmount, 2);
      expect(note.isBalanced, isTrue);

      final operation = note.operations.single;
      expect(operation.operation, InvestmentOperationEnum.buy);
      expect(operation.market, BrokerageMarketEnum.spot);
      expect(operation.security, "BTGTEVA AUVP CI");
      expect(operation.ticker, isEmpty);
      expect(operation.quantity, 1);
      expect(operation.price, 11650);
      expect(operation.grossAmount, 11650);
      expect(operation.isDayTrade, isFalse);
    } );

    test( 'should read one note per page of the Nu Invest PDF', () {
      // Act
      final notes = SinacorNoteParser.parse([nubankFirstPage, nubankSecondPage]);

      // Assert
      expect(notes.map((note) => note.id), ["62169875000179_5079", "62169875000179_4231"]);
      expect(notes.first.brokerName, "Nu Invest");
      expect(notes.first.tradeDate, DateTime(2026, 12));
      // 0,57 + 0,12 + 0,06 of fees.
      expect(notes.first.feesAmount, 75);
      expect(notes.first.operations.single.security, "GRAO LFTB 2Y F11");
      expect(notes.first.operations.single.grossAmount, 258700);
      expect(notes.last.operations.map((operation) => operation.quantity), [74, 130]);
      expect(notes.last.netAmount, -540313);
      expect(notes.last.feesAmount, 161);
    } );

    test( 'should join the pages of a note that continues on the next page', () {
      // Arrange: the first page has only the operations, the second one the totals.
      const first = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 900 Folha 1 Data pregão 05/11/2026
C.N.P.J: 02.332.886/0001-04
1-BOVESPA C VISTA PETR4 100 30,00 3.000,00 D
CONTINUA...
''';
      const second = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 900 Folha 2 Data pregão 05/11/2026
C.N.P.J: 02.332.886/0001-04
1-BOVESPA V VISTA PETR4 100 31,00 3.100,00 C
Líquido para 07/11/2026 99,00 C
''';

      // Act
      final notes = SinacorNoteParser.parse([first, second]);

      // Assert
      expect(notes, hasLength(1));
      expect(notes.single.operations, hasLength(2));
      expect(notes.single.netAmount, 9900);
      expect(notes.single.feesAmount, 100);
      // Unknown broker: the CNPJ is shown.
      expect(notes.single.brokerName, "CNPJ 02.332.886/0001-04");
    } );

    test( 'should read tickers, day trade, fractional market, unsupported markets and the IRRF', () {
      // Arrange
      const page = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 1.234 Data pregão 10/11/2026
C.N.P.J: 13.434.335/0001-60
1-BOVESPA C FRACIONARIO PETR4F PETROBRAS PN N2 D 5 30,00 150,00 D
1-BOVESPA V VISTA PETROBRAS PN N2 D # 100 31,00 3.100,00 C
1-BOVESPA C OPCAO DE COMPRA PETRL400 PETR 40,00 100 1,00 100,00 D
I.R.R.F. s/ operações, base R\$3.100,00 0,15
I.R.R.F. Day Trade 1,00
Líquido para 12/11/2026 2.847,85 C
''';

      // Act
      final note = SinacorNoteParser.parse([page]).single;

      // Assert
      expect(note.number, "1234");
      expect(note.irrfAmount, 115);
      final fractional = note.operations[0];
      expect(fractional.market, BrokerageMarketEnum.fractional);
      expect(fractional.ticker, "PETR4");
      expect(fractional.isDayTrade, isTrue);
      expect(fractional.security, "PETR4F PETROBRAS PN N2");
      final sale = note.operations[1];
      expect(sale.operation, InvestmentOperationEnum.sell);
      expect(sale.isDayTrade, isTrue);
      expect(sale.security, "PETROBRAS PN N2");
      expect(note.operations[2].market, BrokerageMarketEnum.unsupported);
      expect(note.hasUnsupportedOperations, isTrue);
    } );

    test( 'should truncate prices with more than two decimal places', () {
      // Arrange
      const page = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 7 Data pregão 10/11/2026
C.N.P.J: 13.434.335/0001-60
1-BOVESPA C VISTA ABEV3 10 12,3456 123,45 D
Líquido para 12/11/2026 123,45 D
''';

      // Act
      final operation = SinacorNoteParser.parse([page]).single.operations.single;

      // Assert
      expect(operation.price, 1234);
      expect(operation.ticker, "ABEV3");
    } );

    test( 'should ignore pages without a note number and notes without totals or operations', () {
      // Arrange
      const withoutNumber = "NOTA DE CORRETAGEM\nsem número";
      const withoutNet = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 8 Data pregão 10/11/2026
C.N.P.J: 13.434.335/0001-60
1-BOVESPA C VISTA ABEV3 10 12,34 123,40 D
''';
      const withoutOperations = '''
NOTA DE NEGOCIAÇÃO
Nr. nota 9 Data pregão 10/11/2026
C.N.P.J: 13.434.335/0001-60
Líquido para 12/11/2026 0,00 D
''';

      // Act / Assert
      expect(SinacorNoteParser.parse([withoutNumber]), isEmpty);
      expect(SinacorNoteParser.parse([withoutNet]), isEmpty);
      expect(SinacorNoteParser.parse([withoutOperations]), isEmpty);
    } );
  } );
}
