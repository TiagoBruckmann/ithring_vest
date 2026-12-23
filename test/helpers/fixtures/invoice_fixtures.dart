import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/invoice_entity.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

import 'coin_fixtures.dart';

/// Invoice of the "card" (closes on day 3, due on day 10). The default month is open on `releaseNow`
/// (15/11/2026).
InvoiceEntity buildInvoice({
  String cardId = "card",
  int year = 2026,
  int month = 12,
  int amount = 3500,
  CoinEntity coin = brl,
  InvoiceStatusEnum status = InvoiceStatusEnum.open,
} ) {
  return InvoiceEntity(
    cardId: cardId,
    monthKey: "$year-${month.toString().padLeft(2, "0")}",
    closingDate: DateTime(year, month, 3, 12),
    dueDate: DateTime(year, month, 10, 12),
    amount: amount,
    coin: coin,
    status: status,
  );
}
