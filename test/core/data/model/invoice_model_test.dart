import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

import '../../../helpers/fixtures/invoice_fixtures.dart';

void main() {
  group( 'InvoiceModel', () {
    test( 'should write the document shared with the payment routine', () {
      final json = InvoiceModel.fromEntity(buildInvoice()).toJson();

      expect(json["id"], "card_2026-12");
      expect(json["card_id"], "card");
      expect(json["month_key"], "2026-12");
      expect(json["closing_date"], DateTime(2026, 12, 3, 12).toUtc().toIso8601String());
      expect(json["due_date"], DateTime(2026, 12, 10, 12).toUtc().toIso8601String());
      expect(json["amount"], 3500);
      expect(json["coin_acronym"], "BRL");
      expect(json["status"], "open");
      expect(json["paid_at"], isNull);
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
    } );

    test( 'should read back what was written', () {
      final json = InvoiceModel.fromEntity(buildInvoice()).toJson();
      final model = InvoiceModel.fromJson({ ...json, "status": "paid" });

      expect(model.id, "card_2026-12");
      expect(model.amount, 3500);
      expect(model.coin.acronym, "BRL");
      expect(model.dueDate.toLocal(), DateTime(2026, 12, 10, 12));
      expect(model.status, InvoiceStatusEnum.paid);
    } );

    test( 'should refuse a document without a required field', () {
      expect(() => InvoiceModel.fromJson(const {"card_id": "card"}), throwsA(isA<TypeError>()));
    } );
  } );
}
