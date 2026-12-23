import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/account_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late AccountDataSourceImpl dataSource;

  final model = AccountModel.fromJson(accountJson(id: "checking"));

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = AccountDataSourceImpl(db, utils);
  } );

  AccountDataSourceImpl unauthorized() => AccountDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));
  AccountDataSourceImpl failing( Object error ) => AccountDataSourceImpl(failingFirestore(error), utils);

  group( 'AccountDataSourceImpl.getUserAccounts', () {
    test( 'should return only the accounts of accounts/{uid}/{uid} matching the blocked filter', () async {
      // Arrange
      final accounts = db.collection("accounts").doc("uid").collection("uid");
      await accounts.doc("open").set(accountJson(id: "open"));
      await accounts.doc("blocked").set(accountJson(id: "blocked", isBlocked: true));
      await db.collection("accounts").doc("other").collection("other").doc("x").set(accountJson(id: "x"));

      // Act
      final result = await dataSource.getUserAccounts(false);

      // Assert
      expect(result.map((account) => account.id), ["open"]);
      expect(result.first.amountInCents, 150050);
      expect(result.first.coinAcronym, "BRL");
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getUserAccounts(false), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getUserAccounts(false), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should use the error description when the FirebaseException has no message', () async {
      await expectLater(
        failing(firestoreError(message: null)).getUserAccounts(false),
        throwsA(isA<ServerExceptions>().having((e) => e.message, "message", contains("cloud_firestore"))),
      );
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await db.collection("accounts").doc("uid").collection("uid").doc("bad").set({"id": "bad", "is_blocked": false});

      // Act / Assert
      await expectLater(dataSource.getUserAccounts(false), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AccountDataSourceImpl.createUserAccount', () {
    test( 'should write the account in accounts/{uid}/{uid}/{id} with the amount in minor units', () async {
      // Act
      await dataSource.createUserAccount(model);

      // Assert
      final doc = await db.collection("accounts").doc("uid").collection("uid").doc("checking").get();
      expect(doc.exists, isTrue);
      expect(doc.data()?["amount"], 150050);
      expect(doc.data()?["coin_acronym"], "BRL");
      expect(doc.data()?["decimal_places"], 2);
    } );

    test( 'should update the register step in the same batch when userStatus is informed', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());

      // Act
      await dataSource.createUserAccount(model, userStatus: {"step_missing": "creditCard"});

      // Assert
      final user = await db.collection("users").doc("uid").get();
      final account = await db.collection("accounts").doc("uid").collection("uid").doc("checking").get();
      expect(user.data()?["step_missing"], "creditCard");
      expect(account.exists, isTrue);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createUserAccount(model), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).createUserAccount(model), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).createUserAccount(model), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AccountDataSourceImpl.updateUserAccount', () {
    test( 'should update the editable fields and keep the currency of the account', () async {
      // Arrange
      final accounts = db.collection("accounts").doc("uid").collection("uid");
      await accounts.doc("checking").set(accountJson(id: "checking", amount: 0));

      // Act
      await dataSource.updateUserAccount(model);

      // Assert
      final doc = await accounts.doc("checking").get();
      expect(doc.data()?["amount"], 150050);
      expect(doc.data()?["coin_acronym"], "BRL");
      expect(doc.data()?["updated_at"], isA<String>());
    } );

    test( 'should keep a balance moved meanwhile when only the status changed', () async {
      // Arrange: loaded with 1.500,50; the invoice payment left 1.000,00.
      final accounts = db.collection("accounts").doc("uid").collection("uid");
      await accounts.doc("checking").set(accountJson(id: "checking", amount: 100000));

      // Act
      await dataSource.updateUserAccount(
        AccountModel.fromJson(accountJson(id: "checking", isBlocked: true)),
        original: AccountModel.fromJson(accountJson(id: "checking")),
      );

      // Assert
      final doc = await accounts.doc("checking").get();
      expect(doc.data()?["amount"], 100000);
      expect(doc.data()?["is_blocked"], isTrue);
    } );

    test( 'should block the informed children and cards in the same batch', () async {
      // Arrange
      final accounts = db.collection("accounts").doc("uid").collection("uid");
      final cards = db.collection("cards").doc("uid").collection("uid");
      await accounts.doc("checking").set(accountJson(id: "checking", amount: 0));
      await accounts.doc("child").set(accountJson(id: "child", amount: 5000));
      await accounts.doc("other").set(accountJson(id: "other", amount: 0));
      await cards.doc("visa").set(cardJson(id: "visa"));
      await cards.doc("master").set(cardJson(id: "master"));

      // Act
      await dataSource.updateUserAccount(
        AccountModel.fromJson(accountJson(id: "checking", amount: 0, isBlocked: true)),
        childrenToBlock: [{"id": "child", "is_blocked": true}],
        cardsToBlock: [{"id": "visa", "is_active": false}],
      );

      // Assert
      expect(( await accounts.doc("checking").get() ).data()?["is_blocked"], isTrue);
      expect(( await accounts.doc("child").get() ).data()?["is_blocked"], isTrue);
      expect(( await accounts.doc("child").get() ).data()?["amount"], 5000);
      expect(( await accounts.doc("other").get() ).data()?["is_blocked"], isFalse);
      expect(( await cards.doc("visa").get() ).data()?["is_active"], isFalse);
      expect(( await cards.doc("visa").get() ).data()?["value_limit"], 100000);
      expect(( await cards.doc("master").get() ).data()?["is_active"], isTrue);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().updateUserAccount(model), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).updateUserAccount(model), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).updateUserAccount(model), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AccountDataSourceImpl.deleteUserAccount', () {
    test( 'should delete accounts/{uid}/{uid}/{id}', () async {
      // Arrange
      final accounts = db.collection("accounts").doc("uid").collection("uid");
      await accounts.doc("checking").set(accountJson(id: "checking", amount: 0));

      // Act
      await dataSource.deleteUserAccount("checking");

      // Assert
      expect(( await accounts.doc("checking").get() ).exists, isFalse);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().deleteUserAccount("checking"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).deleteUserAccount("checking"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).deleteUserAccount("checking"), throwsA(isA<GeneralException>()));
    } );
  } );
}
