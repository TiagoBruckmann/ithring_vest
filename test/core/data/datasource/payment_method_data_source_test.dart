import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/payment_method_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
  } );

  Future<void> seed( String id ) => db.collection("payment_methods").doc(id).set({"id": id, "name": "payment_method.$id", "created_at": "2026-01-01"});

  group( 'PaymentMethodDataSourceImpl.getPaymentMethods', () {
    test( 'should return the methods in the display order', () async {
      // Arrange
      for ( final id in ["ted", "money", "credit", "pix", "unknown"] ) {
        await seed(id);
      }

      // Act
      final result = await PaymentMethodDataSourceImpl(db).getPaymentMethods();

      // Assert
      expect(result.map((method) => method.id), ["pix", "credit", "money", "ted", "unknown"]);
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(PaymentMethodDataSourceImpl(failingFirestore(firestoreError())).getPaymentMethods(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on a corrupted document', () async {
      // Arrange
      await db.collection("payment_methods").doc("broken").set({"id": "broken"});

      // Act / Assert
      await expectLater(PaymentMethodDataSourceImpl(db).getPaymentMethods(), throwsA(isA<GeneralException>()));
    } );
  } );
}
