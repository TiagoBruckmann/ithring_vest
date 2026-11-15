import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/payment_method_model.dart';

import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  group( 'PaymentMethodModel.fromJson', () {
    test( 'should read the id and the i18n name', () {
      // Act
      final model = PaymentMethodModel.fromJson({"id": "pix", "name": "payment_method.pix", "created_at": "2026-01-01"});

      // Assert
      expect(model.id, pixMethod.id);
      expect(model.name, pixMethod.name);
    } );
  } );
}
