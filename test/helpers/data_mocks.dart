import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ithring_vest/core/data/datasource/coin_data_source.dart';
import 'package:ithring_vest/core/data/datasource/type_account_data_source.dart';
import 'package:ithring_vest/core/data/datasource/user_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:mocktail/mocktail.dart';

// Mocktail doubles for the data layer. The "Mocktail" prefix avoids clashing with the
// `MockFirebaseAuth` / `MockUser` fakes exported by firebase_auth_mocks.

class MockCoinDataSource extends Mock implements CoinDataSource {}

class MockTypeAccountDataSource extends Mock implements TypeAccountDataSource {}

class MockUserDataSource extends Mock implements UserDataSource {}

/// Used to force errors that FakeFirebaseFirestore cannot simulate (e.g. on `collection` / `batch`).
class MocktailFirestore extends Mock implements FirebaseFirestore {}

class MocktailFirebaseAuth extends Mock implements FirebaseAuth {}

class MocktailUser extends Mock implements User {}

class MocktailUserCredential extends Mock implements UserCredential {}

/// Forces read/write/delete errors that the in-memory channel of `mockSecureStorage()` cannot simulate.
class MocktailSecureStorage extends Mock implements FlutterSecureStorage {}

class MocktailFirebaseUtils extends Mock implements FirebaseUtils {}

/// Firestore whose entry points (`collection` and `batch`) throw [error], to reach the
/// `on FirebaseException` and generic `catch` branches of the data sources.
MocktailFirestore failingFirestore( Object error ) {
  final db = MocktailFirestore();
  when(() => db.collection(any())).thenThrow(error);
  when(db.batch).thenThrow(error);
  return db;
}

FirebaseException firestoreError( { String? message = "unavailable" } ) => FirebaseException(plugin: "cloud_firestore", message: message);
