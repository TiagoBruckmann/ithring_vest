import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/user_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late UserDataSourceImpl dataSource;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = UserDataSourceImpl(db, utils);
  } );

  group( 'UserDataSourceImpl.updateUser', () {
    test( 'should update the users/{uid} document', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());

      // Act
      await dataSource.updateUser({"step_missing": "accounts"});

      // Assert
      final doc = await db.collection("users").doc("uid").get();
      expect(doc.data()?["step_missing"], "accounts");
      expect(doc.data()?["name"], "Murtagh");
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      // Arrange
      final unauthorized = UserDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));

      // Act / Assert
      await expectLater(unauthorized.updateUser({"name": "x"}), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions with the Firestore message when Firestore fails', () async {
      // Arrange
      final failing = UserDataSourceImpl(failingFirestore(firestoreError()), utils);

      // Act / Assert
      await expectLater(
        failing.updateUser({"name": "x"}),
        throwsA(isA<ServerExceptions>().having((e) => e.message, "message", "unavailable")),
      );
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      // Arrange
      final failing = UserDataSourceImpl(failingFirestore(StateError("boom")), utils);

      // Act / Assert
      await expectLater(failing.updateUser({"name": "x"}), throwsA(isA<GeneralException>()));
    } );
  } );
}
