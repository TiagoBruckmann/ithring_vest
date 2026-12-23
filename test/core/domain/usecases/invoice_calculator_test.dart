import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_calculator.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';

void main() {
  group( 'InvoiceCalculator.openMonth', () {
    test( 'should keep the month before the closing day', () {
      expect(InvoiceCalculator.openMonth(DateTime(2026, 11, 2, 23, 59), closedDay: 3), DateTime(2026, 11));
    } );

    test( 'should go to the next invoice on the closing day and after it', () {
      expect(InvoiceCalculator.openMonth(DateTime(2026, 11, 3), closedDay: 3), DateTime(2026, 12));
      expect(InvoiceCalculator.openMonth(DateTime(2026, 11, 30), closedDay: 3), DateTime(2026, 12));
    } );

    test( 'should turn the year', () {
      expect(InvoiceCalculator.openMonth(DateTime(2026, 12, 3), closedDay: 3), DateTime(2027));
    } );
  } );

  group( 'InvoiceCalculator.create', () {
    test( 'should create an empty open invoice with the days of the card', () {
      final invoice = InvoiceCalculator.create(cardId: "card", month: DateTime(2027), closedDay: 3, dueDay: 10, coin: brl);

      expect(invoice.id, "card_2027-01");
      expect(invoice.closingDate, DateTime(2027, 1, 3, 12));
      expect(invoice.dueDate, DateTime(2027, 1, 10, 12));
      expect(invoice.amount, 0);
      expect(invoice.coin, brl);
      expect(invoice.status, InvoiceStatusEnum.open);
    } );
  } );
}
