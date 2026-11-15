import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/payment_method_model.dart';
import 'package:ithring_vest/core/data/repositories/payment_method_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockPaymentMethodDataSource dataSource;

  setUp( () {
    dataSource = MockPaymentMethodDataSource();
  } );

  group( 'PaymentMethodRepoImpl.getPaymentMethods', () {
    test( 'should return the methods of the data source', () async {
      // Arrange
      const pix = PaymentMethodModel(id: "pix", name: "payment_method.pix");
      when(dataSource.getPaymentMethods).thenAnswer((_) async => [pix]);

      // Act
      final result = await PaymentMethodRepoImpl(dataSource).getPaymentMethods();

      // Assert
      expect(result.getRight().toNullable(), [pix]);
    } );

    test( 'should convert an error into a failure', () async {
      // Arrange
      when(dataSource.getPaymentMethods).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await PaymentMethodRepoImpl(dataSource).getPaymentMethods();

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );
}
