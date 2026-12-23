import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

/// Invoice of a credit card, stored in `invoices/{uid}/{uid}/{cardId}_{yyyy-MM}` (the month of the
/// due date). The spent value of the card is the sum of its invoices that were not paid yet.
class InvoiceEntity extends Equatable {
  final String cardId;

  /// Month of the due date, e.g. "2026-11".
  final String monthKey;

  /// Days of the card when the invoice was created: changing the card only affects new invoices.
  final DateTime closingDate;
  final DateTime dueDate;

  /// Sum of the purchases, in minor units (value x 100) of [coin].
  final int amount;
  final CoinEntity coin;
  final InvoiceStatusEnum status;

  const InvoiceEntity({
    required this.cardId,
    required this.monthKey,
    required this.closingDate,
    required this.dueDate,
    required this.amount,
    required this.coin,
    this.status = InvoiceStatusEnum.open,
  });

  String get id => idOf(cardId, monthKey);

  static String idOf( String cardId, String monthKey ) => "${cardId}_$monthKey";

  /// Closed (from the closing day on) or paid: its purchases and total can no longer change.
  bool isLocked( DateTime now ) {
    final closing = closingDate.toLocal();
    final today = now.toLocal();
    return status.isPaid || !DateTime(today.year, today.month, today.day).isBefore(DateTime(closing.year, closing.month, closing.day));
  }

  @override
  List<Object?> get props => [cardId, monthKey, closingDate, dueDate, amount, coin, status];
}
