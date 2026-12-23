import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/parsers/brokerage_note_parser.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';

void main() {
  group( 'BrokerageNoteParser.parse', () {
    test( 'should choose the reader by the layout of the text', () {
      expect(BrokerageNoteParser.parse([avenueBuyPage]).single.coinAcronym, "USD");
      expect(BrokerageNoteParser.parse([ricoNotePage]).single.coinAcronym, "BRL");
    } );

    test( 'should return no note for an unknown layout', () {
      expect(BrokerageNoteParser.parse(["Extrato bancário", "Página 2"]), isEmpty);
    } );
  } );
}
