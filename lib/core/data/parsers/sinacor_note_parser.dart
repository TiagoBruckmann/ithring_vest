import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

/// Reader of the SINACOR brokerage note ("Nota de negociação" / "Nota de corretagem"), the layout
/// used by most Brazilian brokers. Each page has the number of its note; a note may continue on
/// the next pages, and only its last page has the net value ("Líquido para").
abstract final class SinacorNoteParser {

  static final RegExp _layout = RegExp(r'NOTA\s+DE\s+(NEGOCIA|CORRETAGEM)', caseSensitive: false);
  static final RegExp _number = RegExp(r'N[rº°]\.?\s*(?:da\s+)?nota[^\d]{0,60}?(\d[\d.]*)', caseSensitive: false);
  static final RegExp _tradeDate = RegExp(r'Data\s+preg[ãa]o[\s\S]{0,80}?(\d{2})/(\d{2})/(\d{4})', caseSensitive: false);
  static final RegExp _cnpj = RegExp(r'\d{2}\.\d{3}\.\d{3}/\d{4}-\d{2}');
  static final RegExp _net = RegExp(r'L[íi]quido\s+para\s+\d{2}/\d{2}/\d{4}\s+(-?[\d.]+,\d{2})\s*([DC])?', caseSensitive: false);
  static final RegExp _irrf = RegExp(r'^\s*I\.?\s?R\.?\s?R\.?\s?F\.?.*?(\d[\d.]*,\d{2})\s*([DC])?\s*$', caseSensitive: false, multiLine: true);
  static final RegExp _operation = RegExp(
    r'\b([CV])\s+(VISTA|FRACION[AÁ]RIO|OP[CÇ][AÃ]O\s+DE\s+(?:COMPRA|VENDA)|EXERC(?:[IÍ]CIO)?\s+OPC?\.?\s+(?:DE\s+)?(?:COMPRA|VENDA)|TERMO|LEIL[AÃ]O|FUTURO)\s+(.+?)\s+(\d[\d.]*)\s+(\d[\d.]*,\d+)\s+(\d[\d.]*,\d{2})\s+([DC])\s*$',
    caseSensitive: false,
    multiLine: true,
  );
  static final RegExp _ticker = RegExp(r'^[A-Z]{4}\d{1,2}F?$');

  /// Observation codes of the note ("@", "#", "D" day trade, "F" ...) printed after the security.
  static final RegExp _observation = RegExp(r'^[@#A-Z0-9]$');

  /// Names of the brokers seen in real notes, by CNPJ; the others show the CNPJ.
  static const Map<String, String> _brokers = {
    "13434335000160": "Rico",
    "62169875000179": "Nu Invest",
  };

  static bool accepts( String text ) => _layout.hasMatch(text);

  static List<BrokerageNoteEntity> parse( List<String> pages ) {
    final notes = <BrokerageNoteEntity>[];
    String? number;
    final buffer = StringBuffer();

    void flush() {
      final note = ( number == null ) ? null : _parseNote(number, buffer.toString());
      if ( note != null ) {
        notes.add(note);
      }
      buffer.clear();
    }

    for ( final page in pages ) {
      final pageNumber = _cleanNumber(_number.firstMatch(page)?.group(1));
      if ( pageNumber != null && pageNumber != number ) {
        flush();
        number = pageNumber;
      }
      buffer.writeln(page);
    }
    flush();

    return notes;
  }

  static BrokerageNoteEntity? _parseNote( String number, String text ) {
    final date = _tradeDate.firstMatch(text);
    final net = _net.firstMatch(text);
    final cnpj = _cnpj.firstMatch(text)?.group(0);
    if ( date == null || net == null || cnpj == null ) {
      return null;
    }

    final operations = _operation.allMatches(text).map(_operationOf).toList();
    if ( operations.isEmpty ) {
      return null;
    }

    final netAmount = _toCents(net.group(1) ?? "");
    final irrf = _irrf.allMatches(text).fold(0, (total, match) => total + _toCents(match.group(1) ?? ""));
    final cnpjDigits = cnpj.replaceAll(RegExp(r'\D'), "");

    return BrokerageNoteEntity(
      id: "${cnpjDigits}_$number",
      brokerName: _brokers[cnpjDigits] ?? "CNPJ $cnpj",
      number: number,
      tradeDate: DateTime(int.parse(date.group(3) ?? ""), int.parse(date.group(2) ?? ""), int.parse(date.group(1) ?? "")),
      coinAcronym: "BRL",
      operations: operations,
      irrfAmount: irrf,
      // "D" is a debit to the client (pays), "C" a credit (receives).
      netAmount: ( net.group(2)?.toUpperCase() == "C" ) ? netAmount.abs() : -netAmount.abs(),
    );
  }

  static BrokerageOperationEntity _operationOf( RegExpMatch match ) {
    final market = ( match.group(2) ?? "" ).toUpperCase().replaceAll("Á", "A");
    final tokens = ( match.group(3) ?? "" ).trim().split(RegExp(r'\s+'));
    var isDayTrade = false;
    while ( tokens.length > 1 && _observation.hasMatch(tokens.last) ) {
      isDayTrade = isDayTrade || tokens.last == "D";
      tokens.removeLast();
    }

    final security = tokens.join(" ");
    final ticker = tokens.firstWhere(_ticker.hasMatch, orElse: () => "");

    return BrokerageOperationEntity(
      operation: ( match.group(1)?.toUpperCase() == "C" ) ? InvestmentOperationEnum.buy : InvestmentOperationEnum.sell,
      market: BrokerageMarketEnum.fromSinacor(market),
      security: security,
      // The fractional market adds an "F" to the ticker (PETR4F is PETR4).
      ticker: ticker.endsWith("F") ? ticker.substring(0, ticker.length - 1) : ticker,
      quantity: double.parse(( match.group(4) ?? "" ).replaceAll(".", "")),
      price: _toCents(match.group(5) ?? ""),
      grossAmount: _toCents(match.group(6) ?? ""),
      isDayTrade: isDayTrade,
    );
  }

  static String? _cleanNumber( String? value ) {
    final number = value?.replaceAll(".", "");
    return ( number == null || number.isEmpty ) ? null : number;
  }

  /// "1.234,56" -> 123456 (integer arithmetic; digits after the 2nd decimal place are truncated).
  static int _toCents( String value ) {
    final parts = value.replaceAll(".", "").replaceAll("-", "").split(",");
    final fraction = ( parts.length > 1 ) ? parts[1].padRight(2, "0").substring(0, 2) : "00";
    return int.parse(parts.first) * 100 + int.parse(fraction);
  }
}
