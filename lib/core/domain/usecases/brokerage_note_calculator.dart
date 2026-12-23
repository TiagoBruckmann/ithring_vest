import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

/// Pure rules of the import of a brokerage note: fee allocation, order of the operations and the
/// asset type suggested by the ticker. Money in minor units, integer arithmetic only.
abstract final class BrokerageNoteCalculator {

  /// Account types (liquibase) suggested for a ticker.
  static const String stockType = "default_type_account.stock";
  static const String fiiType = "default_type_account.fii";
  static const String bdrType = "default_type_account.bdr";
  static const String internationalType = "default_type_account.international";

  static final RegExp _b3Ticker = RegExp(r'^[A-Z]{4}(\d{1,2})F?$');

  /// Splits [fees] among the operations in proportion to their gross value (half-even); the
  /// rounding difference goes to the largest operation, so the parts always add up to [fees].
  static List<int> allocateFees( List<BrokerageOperationEntity> operations, int fees ) {
    if ( operations.isEmpty ) {
      return const [];
    }

    final total = operations.fold(0, (sum, operation) => sum + operation.grossAmount);
    if ( fees == 0 || total == 0 ) {
      return List.filled(operations.length, 0);
    }

    final parts = [
      for ( final operation in operations )
        QuoteConverter.divideHalfEven(BigInt.from(fees) * BigInt.from(operation.grossAmount), BigInt.from(total)).toInt(),
    ];

    var largest = 0;
    for ( var i = 1; i < operations.length; i++ ) {
      if ( operations[i].grossAmount > operations[largest].grossAmount ) {
        largest = i;
      }
    }
    parts[largest] += fees - parts.fold(0, (sum, part) => sum + part);

    return parts;
  }

  /// Value recorded for the operation: a purchase costs the gross value plus its fees (they are
  /// part of the average price); a sale receives the gross value minus its fees.
  static int operationAmount( BrokerageOperationEntity operation, int fee ) {
    return operation.operation.isBuy ? operation.grossAmount + fee : operation.grossAmount - fee;
  }

  /// Indexes of [items] in the order they are applied: purchases before sales, keeping the note
  /// order otherwise, so a day trade never goes through a negative position.
  static List<int> applyOrder( List<BrokerageImportItem> items ) {
    return [
      for ( var i = 0; i < items.length; i++ )
        if ( items[i].operation.operation.isBuy ) i,
      for ( var i = 0; i < items.length; i++ )
        if ( items[i].operation.operation.isSell ) i,
    ];
  }

  /// Account type suggested for [ticker]: an international asset outside the BRL notes, and by
  /// the B3 suffix otherwise (3 to 8 stock, 11 real estate fund, 32 to 35 and 39 BDR). Null when
  /// the suffix is ambiguous or unknown (e.g. 11 may also be an ETF or a unit): the user chooses.
  static String? suggestType( String ticker, { required String coinAcronym } ) {
    if ( coinAcronym != "BRL" ) {
      return internationalType;
    }

    final match = _b3Ticker.firstMatch(BrokerageImportItem.normalize(ticker));
    final suffix = int.tryParse(match?.group(1) ?? "");
    return switch ( suffix ) {
      null => null,
      >= 3 && <= 8 => stockType,
      11 => fiiType,
      32 || 33 || 34 || 35 || 39 => bdrType,
      _ => null,
    };
  }
}
