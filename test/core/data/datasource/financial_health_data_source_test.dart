import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/financial_health_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/financial_health_record_model.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/financial_health_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late FinancialHealthDataSourceImpl dataSource;

  FinancialHealthRecordModel record( String monthKey, { int score = 80 } ) {
    return FinancialHealthRecordModel.fromEntity(buildHealthRecord(monthKey, evaluation: buildEvaluation(score: score)));
  }

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = FinancialHealthDataSourceImpl(db, utils);
  } );

  FinancialHealthDataSourceImpl unauthorized() => FinancialHealthDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()));
  FinancialHealthDataSourceImpl failing( Object error ) => FinancialHealthDataSourceImpl(failingFirestore(error), utils);

  group( 'FinancialHealthDataSourceImpl.getRecords', () {
    test( 'should return the records from the month on, oldest first', () async {
      // Arrange
      final records = db.collection("financial_health").doc("uid").collection("uid");
      for ( final month in ["2026-11", "2026-05", "2026-08", "2025-12"] ) {
        await records.doc(month).set(record(month).toJson());
      }

      // Act
      final result = await dataSource.getRecords(fromMonthKey: "2026-05");

      // Assert
      expect(result.map((item) => item.monthKey), ["2026-05", "2026-08", "2026-11"]);
      expect(result.first.evaluation.score, 80);
    } );

    test( 'should never read the records of another user', () async {
      // Arrange
      await db.collection("financial_health").doc("other").collection("other").doc("2026-11").set(record("2026-11").toJson());

      // Act / Assert
      expect(await dataSource.getRecords(fromMonthKey: "2026-01"), isEmpty);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getRecords(fromMonthKey: "2026-01"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getRecords(fromMonthKey: "2026-01"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should use the error itself as the message when Firestore fails without one', () async {
      await expectLater(
        failing(firestoreError(message: null)).getRecords(fromMonthKey: "2026-01"),
        throwsA(isA<ServerExceptions>().having((error) => error.message, "message", contains("cloud_firestore"))),
      );
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await db.collection("financial_health").doc("uid").collection("uid").doc("2026-11").set({"month_key": "2026-11"});

      // Act / Assert
      await expectLater(dataSource.getRecords(fromMonthKey: "2026-01"), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'FinancialHealthDataSourceImpl.saveRecord', () {
    test( 'should write the record in financial_health/{uid}/{uid}/{yyyy-MM}', () async {
      // Act
      await dataSource.saveRecord(record("2026-11"));

      // Assert
      final doc = await db.collection("financial_health").doc("uid").collection("uid").doc("2026-11").get();
      expect(doc.data(), record("2026-11").toJson());
    } );

    test( 'should overwrite the record of the same month', () async {
      // Arrange
      await dataSource.saveRecord(record("2026-11", score: 40));

      // Act
      await dataSource.saveRecord(record("2026-11", score: 75));

      // Assert
      final result = await dataSource.getRecords(fromMonthKey: "2026-11");
      expect(result.single.evaluation.score, 75);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().saveRecord(record("2026-11")), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).saveRecord(record("2026-11")), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should use the error itself as the message when Firestore fails without one', () async {
      await expectLater(
        failing(firestoreError(message: null)).saveRecord(record("2026-11")),
        throwsA(isA<ServerExceptions>().having((error) => error.message, "message", contains("cloud_firestore"))),
      );
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).saveRecord(record("2026-11")), throwsA(isA<GeneralException>()));
    } );
  } );
}
