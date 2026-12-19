import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/goal_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/goal_model.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/financial_health_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late GoalDataSourceImpl dataSource;

  final now = DateTime.utc(2026, 11, 19, 12);

  Map<String, dynamic> goalJson( String id, { String name = "Trip" } ) {
    return GoalModel.fromEntity(buildGoal(id: id, name: name)).toJson(now: now);
  }

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = GoalDataSourceImpl(db, utils);
  } );

  GoalDataSourceImpl unauthorized() => GoalDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));
  GoalDataSourceImpl failing( Object error ) => GoalDataSourceImpl(failingFirestore(error), utils);

  group( 'GoalDataSourceImpl.getGoals', () {
    test( 'should return the goals of goals/{uid}/{uid}', () async {
      // Arrange
      final goals = db.collection("goals").doc("uid").collection("uid");
      await goals.doc("trip").set(goalJson("trip"));
      await goals.doc("house").set(goalJson("house", name: "House"));
      // Another user's goals are never read.
      await db.collection("goals").doc("other").collection("other").doc("car").set(goalJson("car"));

      // Act
      final result = await dataSource.getGoals();

      // Assert
      expect(result.map((goal) => goal.id), unorderedEquals(["trip", "house"]));
      expect(result.first.targetAmount, 1000000);
      expect(result.first.coinAcronym, "BRL");
    } );

    test( 'should return an empty list when the user has no goals', () async {
      expect(await dataSource.getGoals(), isEmpty);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getGoals(), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getGoals(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should use the error itself as the message when Firestore fails without one', () async {
      await expectLater(
        failing(firestoreError(message: null)).getGoals(),
        throwsA(isA<ServerExceptions>().having((error) => error.message, "message", contains("cloud_firestore"))),
      );
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await db.collection("goals").doc("uid").collection("uid").doc("bad").set({"id": "bad"});

      // Act / Assert
      await expectLater(dataSource.getGoals(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'GoalDataSourceImpl.createGoal', () {
    test( 'should write the goal in goals/{uid}/{uid}/{id}', () async {
      // Act
      await dataSource.createGoal(goalJson("trip"));

      // Assert
      final doc = await db.collection("goals").doc("uid").collection("uid").doc("trip").get();
      expect(doc.data(), goalJson("trip"));
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createGoal(goalJson("trip")), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).createGoal(goalJson("trip")), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when the goal has no id', () async {
      await expectLater(dataSource.createGoal({"name": "Trip"}), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'GoalDataSourceImpl.updateGoal', () {
    test( 'should update only the informed fields of the goal', () async {
      // Arrange
      await dataSource.createGoal(goalJson("trip"));
      final changed = GoalModel.fromEntity(buildGoal(id: "trip", name: "Europe", targetAmount: 2000000, importance: GoalImportanceEnum.high));

      // Act
      await dataSource.updateGoal(changed.updateJson(now: DateTime.utc(2026, 12, 2)));

      // Assert
      final doc = ( await db.collection("goals").doc("uid").collection("uid").doc("trip").get() ).data();
      expect(doc?["name"], "Europe");
      expect(doc?["target_amount"], 2000000);
      expect(doc?["importance"], "high");
      expect(doc?["updated_at"], "2026-12-02T00:00:00.000Z");
      expect(doc?["created_at"], "2026-11-19T12:00:00.000Z");
      expect(doc?["coin_acronym"], "BRL");
    } );

    test( 'should throw ServerExceptions when the goal does not exist (Firestore not-found)', () async {
      await expectLater(dataSource.updateGoal(goalJson("missing")), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().updateGoal(goalJson("trip")), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).updateGoal(goalJson("trip")), throwsA(isA<ServerExceptions>()));
    } );
  } );

  group( 'GoalDataSourceImpl.deleteGoal', () {
    test( 'should delete the goal document', () async {
      // Arrange
      await dataSource.createGoal(goalJson("trip"));

      // Act
      await dataSource.deleteGoal("trip");

      // Assert
      final doc = await db.collection("goals").doc("uid").collection("uid").doc("trip").get();
      expect(doc.exists, isFalse);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().deleteGoal("trip"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).deleteGoal("trip"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).deleteGoal("trip"), throwsA(isA<GeneralException>()));
    } );
  } );
}
