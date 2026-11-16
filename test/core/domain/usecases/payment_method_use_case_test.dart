import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  group( 'PaymentMethodUseCase.getPaymentMethods', () {
    test( 'should return the methods of the repo', () async {
      // Arrange
      final repo = MockPaymentMethodRepo();
      when(repo.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));

      // Act
      final result = await PaymentMethodUseCase(repo).getPaymentMethods();

      // Assert
      expect(result.getRight().toNullable(), samplePaymentMethods);
    } );
  } );
}
