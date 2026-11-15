import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';

import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  group( 'PaymentMethodEntity', () {
    test( 'should identify the credit method by its name', () {
      // Act / Assert
      expect(creditMethod.isCredit, isTrue);
      expect(pixMethod.isCredit, isFalse);
    } );

    test( 'should follow the display order and send unknown methods to the end', () {
      // Arrange
      const unknown = PaymentMethodEntity(id: "x", name: "payment_method.crypto");

      // Act / Assert
      expect(pixMethod.displayPriority, 0);
      expect(creditMethod.displayPriority, 1);
      expect(debitMethod.displayPriority, 2);
      expect(unknown.displayPriority, PaymentMethodEntity.displayOrder.length);
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(const PaymentMethodEntity(id: "pix", name: "payment_method.pix"), pixMethod);
      expect(pixMethod == creditMethod, isFalse);
    } );
  } );
}
