import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/type_account_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late TypeAccountDataSourceImpl dataSource;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () async {
    db = FakeFirebaseFirestore();
    dataSource = TypeAccountDataSourceImpl(db);
    await db.collection("default_type_accounts").doc("checking").set(typeAccountJson(id: "checking", showInUserRegister: true));
    await db.collection("default_type_accounts").doc("bitcoin").set(typeAccountJson(id: "bitcoin", showInUserRegister: false));
  } );

  TypeAccountDataSourceImpl failing( Object error ) => TypeAccountDataSourceImpl(failingFirestore(error));

  Future<void> addCorruptedDocument( bool showInUserRegister ) async {
    await db.collection("default_type_accounts").doc("bad").set({"id": "bad", "show_in_user_register": showInUserRegister});
  }

  group( 'TypeAccountDataSourceImpl.getUserRegisterTypeAccounts', () {
    test( 'should return only the types shown in the user register', () async {
      // Act
      final result = await dataSource.getUserRegisterTypeAccounts();

      // Assert
      expect(result.map((type) => type.id), ["checking"]);
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getUserRegisterTypeAccounts(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await addCorruptedDocument(true);

      // Act / Assert
      await expectLater(dataSource.getUserRegisterTypeAccounts(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'TypeAccountDataSourceImpl.getAllTypeAccounts', () {
    test( 'should return every type, including the ones shown in the user register', () async {
      // Act
      final result = await dataSource.getAllTypeAccounts();

      // Assert
      expect(result.map((type) => type.id), unorderedEquals(["checking", "bitcoin"]));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getAllTypeAccounts(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await addCorruptedDocument(false);

      // Act / Assert
      await expectLater(dataSource.getAllTypeAccounts(), throwsA(isA<GeneralException>()));
    } );
  } );
}
