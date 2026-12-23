import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/card_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late CardDataSourceImpl dataSource;

  final model = CardModel.fromJson(cardJson(id: "visa"));

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = CardDataSourceImpl(db, utils);
  } );

  CardDataSourceImpl unauthorized() => CardDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));
  CardDataSourceImpl failing( Object error ) => CardDataSourceImpl(failingFirestore(error), utils);

  group( 'CardDataSourceImpl.getCards', () {
    test( 'should return the cards of cards/{uid}/{uid} with the active ones first', () async {
      // Arrange
      final cards = db.collection("cards").doc("uid").collection("uid");
      await cards.doc("a_inactive").set(cardJson(id: "a_inactive", isActive: false));
      await cards.doc("b_active").set(cardJson(id: "b_active"));

      // Act
      final result = await dataSource.getCards();

      // Assert
      expect(result.map((card) => card.id), ["b_active", "a_inactive"]);
      expect(result.first.valueLimitInCents, 100000);
    } );

    test( 'should return an empty list when the user has no cards', () async {
      expect(await dataSource.getCards(), isEmpty);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getCards(), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getCards(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await db.collection("cards").doc("uid").collection("uid").doc("bad").set({"id": "bad"});

      // Act / Assert
      await expectLater(dataSource.getCards(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CardDataSourceImpl.createCard', () {
    test( 'should write the card in cards/{uid}/{uid}/{id} with values in minor units', () async {
      // Act
      await dataSource.createCard(model);

      // Assert
      final doc = await db.collection("cards").doc("uid").collection("uid").doc("visa").get();
      expect(doc.data()?["value_limit"], 100000);
      expect(doc.data()?["value_spent"], 25000);
      expect(doc.data()?["coin_acronym"], "BRL");
    } );

    test( 'should update the register step in the same batch when userStatus is informed', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());

      // Act
      await dataSource.createCard(model, userStatus: {"step_missing": "", "is_register_finished": true});

      // Assert
      final user = await db.collection("users").doc("uid").get();
      final card = await db.collection("cards").doc("uid").collection("uid").doc("visa").get();
      expect(user.data()?["step_missing"], "");
      expect(card.exists, isTrue);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createCard(model), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).createCard(model), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).createCard(model), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CardDataSourceImpl.updateCard', () {
    test( 'should update the card document informed by the id', () async {
      // Arrange
      final cards = db.collection("cards").doc("uid").collection("uid");
      await cards.doc("visa").set(cardJson(id: "visa"));

      // Act
      await dataSource.updateCard({"id": "visa", "is_active": false});

      // Assert
      final doc = await cards.doc("visa").get();
      expect(doc.data()?["is_active"], isFalse);
      expect(doc.data()?["value_limit"], 100000);
    } );

    test( 'should recalculate the percentage from the stored spent value', () async {
      // Arrange
      final cards = db.collection("cards").doc("uid").collection("uid");
      await cards.doc("visa").set(cardJson(id: "visa"));

      // Act
      await dataSource.updateCard({"id": "visa", "value_limit": 50000});

      // Assert: 250,00 of 500,00 = 50%.
      final doc = await cards.doc("visa").get();
      expect(doc.data()?["value_spent"], 25000);
      expect(doc.data()?["percentage"], 5000);
    } );

    test( 'should refuse a card that does not exist', () async {
      await expectLater(
        dataSource.updateCard({"id": "gone"}),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", CardDataSourceImpl.notFoundKey)),
      );
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().updateCard({"id": "visa"}), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).updateCard({"id": "visa"}), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when the card has no id', () async {
      await expectLater(dataSource.updateCard({"is_active": false}), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CardDataSourceImpl.deleteCard', () {
    test( 'should delete cards/{uid}/{uid}/{id}', () async {
      // Arrange
      final cards = db.collection("cards").doc("uid").collection("uid");
      await cards.doc("visa").set(cardJson(id: "visa"));

      // Act
      await dataSource.deleteCard("visa");

      // Assert
      expect(( await cards.doc("visa").get() ).exists, isFalse);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().deleteCard("visa"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).deleteCard("visa"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).deleteCard("visa"), throwsA(isA<GeneralException>()));
    } );
  } );
}
