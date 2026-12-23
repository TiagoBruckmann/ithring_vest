import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/invoice_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/invoice_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
  } );

  group( 'InvoiceDataSourceImpl.getInvoice', () {
    test( 'should read invoices/{uid}/{uid}/{id}', () async {
      await db.doc("invoices/uid/uid/card_2026-12").set(InvoiceModel.fromEntity(buildInvoice()).toJson());

      final result = await InvoiceDataSourceImpl(db, utils).getInvoice("card_2026-12");

      expect(result?.id, "card_2026-12");
      expect(result?.amount, 3500);
    } );

    test( 'should return null when the invoice does not exist', () async {
      expect(await InvoiceDataSourceImpl(db, utils).getInvoice("card_2026-12"), isNull);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      final dataSource = InvoiceDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));
      await expectLater(dataSource.getInvoice("card_2026-12"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      final dataSource = InvoiceDataSourceImpl(failingFirestore(firestoreError()), utils);
      await expectLater(dataSource.getInvoice("card_2026-12"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on a corrupted document', () async {
      await db.doc("invoices/uid/uid/card_2026-12").set({"id": "card_2026-12"});
      await expectLater(InvoiceDataSourceImpl(db, utils).getInvoice("card_2026-12"), throwsA(isA<GeneralException>()));
    } );
  } );
}
