import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/invoice_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';

/// Pure rules of the credit card invoices. The closing day is always before the due day, in the
/// same month (product rule).
abstract final class InvoiceCalculator {
  /// Month (first day) of the invoice that is open on [day]. The closing day already belongs to the
  /// next invoice.
  static DateTime openMonth( DateTime day, { required int closedDay }) {
    final local = day.toLocal();
    return DateTime(local.year, local.month + ( ( local.day < closedDay ) ? 0 : 1 ));
  }

  /// Empty invoice of [month]. The dates are kept at noon (local), so the UTC date persisted never
  /// moves to another day.
  static InvoiceEntity create({
    required String cardId,
    required DateTime month,
    required int closedDay,
    required int dueDay,
    required CoinEntity coin,
  }) {
    return InvoiceEntity(
      cardId: cardId,
      monthKey: ReleaseEntity.monthKeyOf(month),
      closingDate: DateTime(month.year, month.month, closedDay, 12),
      dueDate: DateTime(month.year, month.month, dueDay, 12),
      amount: 0,
      coin: coin,
    );
  }
}
