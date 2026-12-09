import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../../../helpers/mocks.dart';

void main() {
  late MockPaymentMethodUseCase paymentMethodUseCase;
  late PaymentMethodMobx store;

  setUp( () {
    paymentMethodUseCase = MockPaymentMethodUseCase();
    store = PaymentMethodMobx(paymentMethodUseCase);
  } );

  group( 'PaymentMethodMobx.getPaymentMethods', () {
    test( 'should load once per session', () async {
      // Arrange
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));

      // Act
      await store.getPaymentMethods();
      await store.getPaymentMethods();

      // Assert
      verify(paymentMethodUseCase.getPaymentMethods).called(1);
      expect(store.isLoaded, isTrue);
      expect(store.paymentMethods, samplePaymentMethods);
      expect(store.loadResult, isNull);
    } );

    test( 'should reload when forced', () async {
      // Arrange
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));
      await store.getPaymentMethods();
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[pixMethod]));

      // Act
      await store.getPaymentMethods(forceRefresh: true);

      // Assert
      verify(paymentMethodUseCase.getPaymentMethods).called(2);
      expect(store.paymentMethods, [pixMethod]);
    } );

    test( 'should expose the failure and try again on the next call', () async {
      // Arrange
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.getPaymentMethods();

      // Assert
      expect(store.isLoaded, isFalse);
      expect(store.paymentMethods, isEmpty);
      expect(store.loadResult, isA<StoreFailure>().having((result) => result.message, "message", "toast.error.server"));

      // A successful retry clears the failure.
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[pixMethod]));
      await store.getPaymentMethods();
      expect(store.isLoaded, isTrue);
      expect(store.loadResult, isNull);
    } );

    test( 'should share the load in progress with the callers that arrive before it ends', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<PaymentMethodEntity>>>();
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) => completer.future);

      // Act
      final first = store.getPaymentMethods();
      final second = store.getPaymentMethods();
      completer.complete(right(<PaymentMethodEntity>[pixMethod]));
      await Future.wait([first, second]);

      // Assert
      verify(paymentMethodUseCase.getPaymentMethods).called(1);
      expect(store.paymentMethods, [pixMethod]);
    } );
  } );

  group( 'PaymentMethodMobx.reset', () {
    test( 'should clear the methods and load again on the next call', () async {
      // Arrange
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));
      await store.getPaymentMethods();

      // Act
      store.reset();

      // Assert
      expect(store.isLoaded, isFalse);
      expect(store.paymentMethods, isEmpty);
      expect(store.loadResult, isNull);
      await store.getPaymentMethods();
      verify(paymentMethodUseCase.getPaymentMethods).called(2);
    } );
  } );
}
