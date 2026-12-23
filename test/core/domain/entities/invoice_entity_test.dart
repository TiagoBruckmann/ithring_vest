import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

import '../../../helpers/fixtures/invoice_fixtures.dart';

void main() {
  group( 'InvoiceEntity', () {
    test( 'should be identified by the card and the month of the due date', () {
      expect(buildInvoice().id, "card_2026-12");
    } );

    test( 'should be locked from the closing day on', () {
      final invoice = buildInvoice();

      expect(invoice.isLocked(DateTime(2026, 12, 2, 23, 59)), isFalse);
      expect(invoice.isLocked(DateTime(2026, 12, 3)), isTrue);
      expect(invoice.isLocked(DateTime(2026, 12, 20)), isTrue);
    } );

    test( 'should be locked when paid, even before the closing day', () {
      expect(buildInvoice(status: InvoiceStatusEnum.paid).isLocked(DateTime(2026, 11, 15)), isTrue);
    } );

    test( 'should compare by value', () {
      expect(buildInvoice(), buildInvoice());
      expect(buildInvoice() == buildInvoice(amount: 1), isFalse);
    } );
  } );
}
