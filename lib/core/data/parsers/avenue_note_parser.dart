import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

/// Reader of the trade confirmation of Avenue Securities (USD). Each trade row is followed by its
/// amounts; an amount in parentheses is a credit to the client (a sale).
abstract final class AvenueNoteParser {

  static final RegExp _layout = RegExp(r'AVENUE\s+SECURITIES', caseSensitive: false);
  static final RegExp _row = RegExp(
    r'^\s*(\S+)\s+(.+?)\s+[A-Z]\s+(Buy|Sell)\s+(-?[\d,]*\.?\d+)\s+([\d,]*\.?\d+)\s+(\d{1,2})/(\d{1,2})/(\d{4})\s+\d{1,2}/\d{1,2}/\d{4}',
    caseSensitive: false,
    multiLine: true,
  );
  static final RegExp _principal = RegExp(r'Principal\s+Amount\s+(\()?\$([\d,]+\.\d{2})', caseSensitive: false);
  static final RegExp _netAmount = RegExp(r'Net\s+Amount\s+(\()?\$([\d,]+\.\d{2})', caseSensitive: false);
  static final RegExp _isin = RegExp(r'^([A-Z]{2}[A-Z0-9]{9}\d)\.[A-Z]{2}$');

  static bool accepts( String text ) => _layout.hasMatch(text) && _row.hasMatch(text);

  static List<BrokerageNoteEntity> parse( List<String> pages ) {
    final text = pages.join("\n");
    final rows = _row.allMatches(text).toList();
    final operations = <BrokerageOperationEntity>[];
    var netAmount = 0;
    DateTime? tradeDate;

    for ( var i = 0; i < rows.length; i++ ) {
      final row = rows[i];
      // The amounts of a trade are between its row and the next one.
      final end = ( i + 1 < rows.length ) ? rows[i + 1].start : text.length;
      final block = text.substring(row.end, end);
      final principal = _principal.firstMatch(block);
      final net = _netAmount.firstMatch(block);
      if ( principal == null || net == null ) {
        return const [];
      }

      final isBuy = row.group(3)?.toLowerCase() == "buy";
      final symbol = row.group(1) ?? "";
      operations.add(BrokerageOperationEntity(
        operation: isBuy ? InvestmentOperationEnum.buy : InvestmentOperationEnum.sell,
        market: BrokerageMarketEnum.spot,
        security: "$symbol ${row.group(2) ?? ""}".trim(),
        ticker: _isin.firstMatch(symbol)?.group(1) ?? symbol,
        quantity: double.parse(( row.group(4) ?? "" ).replaceAll(",", "").replaceAll("-", "")),
        price: _toCents(row.group(5) ?? ""),
        grossAmount: _toCents(principal.group(2) ?? ""),
      ));

      final value = _toCents(net.group(2) ?? "");
      netAmount += ( net.group(1) == null ) ? -value : value;
      tradeDate ??= DateTime(int.parse(row.group(8) ?? ""), int.parse(row.group(6) ?? ""), int.parse(row.group(7) ?? ""));
    }

    final date = tradeDate;
    if ( date == null ) {
      return const [];
    }

    return [
      BrokerageNoteEntity(
        id: _idOf(date, operations),
        brokerName: "Avenue Securities",
        number: "",
        tradeDate: date,
        coinAcronym: "USD",
        operations: operations,
        netAmount: netAmount,
      ),
    ];
  }

  /// The confirmation has no number: the id is made of the trade data, so the same confirmation
  /// always has the same id.
  static String _idOf( DateTime date, List<BrokerageOperationEntity> operations ) {
    final day = "${date.year}${date.month.toString().padLeft(2, "0")}${date.day.toString().padLeft(2, "0")}";
    final trades = operations.map((operation) => "${operation.ticker}-${operation.operation.name}-${operation.quantity}-${operation.grossAmount}").join("_");
    return "avenue_${day}_$trades".replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), "");
  }

  /// "1,234.56" -> 123456 (integer arithmetic; digits after the 2nd decimal place are truncated).
  static int _toCents( String value ) {
    final parts = value.replaceAll(",", "").split(".");
    final fraction = ( parts.length > 1 ) ? parts[1].padRight(2, "0").substring(0, 2) : "00";
    return int.parse(parts.first.isEmpty ? "0" : parts.first) * 100 + int.parse(fraction);
  }
}
