import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

void main() {
  group( 'InvoiceStatusEnum', () {
    test( 'should read the persisted name', () {
      expect(InvoiceStatusEnum.fromName("open").isPaid, isFalse);
      expect(InvoiceStatusEnum.fromName("paid").isPaid, isTrue);
    } );

    test( 'should refuse an unknown name (corrupted document)', () {
      expect(() => InvoiceStatusEnum.fromName("closed"), throwsFormatException);
    } );
  } );
}
