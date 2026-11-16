import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/category_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late CategoryDataSourceImpl dataSource;

  /// `categories/{yyyy-MM}/{uid}/{id}`: the month key is the local budget month of the injected clock.
  const clock = _FixedClock(2026, 3);
  final categoryPath = RegExp(r'^categories/2026-03/uid/');

  CategoryModel category( String id, { int valueLimit = 50000 } ) {
    return CategoryModel(id, "name_$id", null, false, true, valueLimit, 0, 0, 2, coinAcronym: "BRL", coinSymbol: "R\$", thousandSeparator: ".", decimalSeparator: ",");
  }

  /// Writes [json] straight into the current month, without the data source.
  Future<void> seed( Map<String, dynamic> json ) => db.collection("categories").doc("2026-03").collection("uid").doc(json["id"] as String).set(json);

  List<CategoryModel> categories( int length ) => List.generate(length, (index) => category("c$index"));

  Future<List<Map<String, dynamic>>> savedCategories() async {
    final snapshot = await db.collectionGroup("uid").get();
    return snapshot.docs
      .where((doc) => categoryPath.hasMatch(doc.reference.path))
      .map((doc) => doc.data())
      .toList();
  }

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () async {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = CategoryDataSourceImpl(db, utils, clock);
    await db.collection("users").doc("uid").set(userJson());
  } );

  CategoryDataSourceImpl unauthorized() => CategoryDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()), clock);
  CategoryDataSourceImpl failing( Object error ) => CategoryDataSourceImpl(failingFirestore(error), utils, clock);

  group( 'CategoryDataSourceImpl.getDefaultCategories', () {
    test( 'should return essential expenses, then other expenses, then revenues', () async {
      // Arrange
      final defaults = db.collection("default_categories");
      await defaults.doc("salary").set(categoryJson(id: "salary", isRevenue: true));
      await defaults.doc("leisure").set(categoryJson(id: "leisure"));
      await defaults.doc("house").set(categoryJson(id: "house", isEssentialExpense: true));

      // Act
      final result = await dataSource.getDefaultCategories();

      // Assert
      expect(result.map((category) => category.id), ["house", "leisure", "salary"]);
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getDefaultCategories(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await db.collection("default_categories").doc("bad").set({"id": "bad"});

      // Act / Assert
      await expectLater(dataSource.getDefaultCategories(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.getUserCategories', () {
    test( 'should read the categories of the current month ordered by priority', () async {
      // Arrange
      await seed(categoryJson(id: "salary", isRevenue: true));
      await seed(categoryJson(id: "house", isEssentialExpense: true));

      // Act
      final result = await dataSource.getUserCategories();

      // Assert
      expect(result.map((category) => category.id), ["house", "salary"]);
      expect(result.first.valueLimit, 50000);
    } );

    test( 'should read the categories of the informed budget month', () async {
      // Arrange
      await seed(categoryJson(id: "house", isEssentialExpense: true));
      await db.collection("categories").doc("2026-02").collection("uid").doc("old").set(categoryJson(id: "old"));

      // Act
      final result = await dataSource.getUserCategories(monthKey: "2026-02");

      // Assert
      expect(result.map((category) => category.id), ["old"]);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getUserCategories(), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getUserCategories(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a document is corrupted', () async {
      // Arrange
      await seed({"id": "bad"});

      // Act / Assert
      await expectLater(dataSource.getUserCategories(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.createUserCategories', () {
    test( 'should write every category in categories/{yyyy-MM}/{uid}/{id}', () async {
      // Act
      await dataSource.createUserCategories([category("house"), category("food")]);

      // Assert
      final saved = await savedCategories();
      expect(saved.map((json) => json["id"]), unorderedEquals(["house", "food"]));
      expect(saved.first["coin_acronym"], "BRL");
    } );

    test( 'should update the register step together with the categories', () async {
      // Act
      await dataSource.createUserCategories([category("house")], userStatus: {"step_missing": "categoriesSelected"});

      // Assert
      final user = await db.collection("users").doc("uid").get();
      expect(user.data()?["step_missing"], "categoriesSelected");
      expect(await savedCategories(), hasLength(1));
    } );

    test( 'should only update the register step when there are no categories', () async {
      // Act
      await dataSource.createUserCategories([], userStatus: {"step_missing": "accounts"});

      // Assert
      final user = await db.collection("users").doc("uid").get();
      expect(user.data()?["step_missing"], "accounts");
      expect(await savedCategories(), isEmpty);
    } );

    test( 'should split more than 499 categories in several batches of at most 500 writes', () async {
      // Act
      await dataSource.createUserCategories(categories(1000), userStatus: {"step_missing": "categoriesSelected"});

      // Assert
      final user = await db.collection("users").doc("uid").get();
      expect(await savedCategories(), hasLength(1000));
      expect(user.data()?["step_missing"], "categoriesSelected");
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createUserCategories([category("house")]), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).createUserCategories([category("house")]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).createUserCategories([category("house")]), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.createUserCategory', () {
    test( 'should write the category of the current month', () async {
      // Act
      await dataSource.createUserCategory(category("house"));

      // Assert
      final saved = ( await savedCategories() ).single;
      expect(saved["id"], "house");
      expect(saved["coin_acronym"], "BRL");
      expect(saved["value_spent"], 0);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createUserCategory(category("house")), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).createUserCategory(category("house")), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).createUserCategory(category("house")), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.updateUserCategories', () {
    test( 'should update the limits of the categories and the register step', () async {
      // Arrange
      await dataSource.createUserCategories([category("house"), category("food")]);

      // Act
      await dataSource.updateUserCategories([category("house", valueLimit: 90000), category("food", valueLimit: 10000)], userStatus: {"step_missing": "accounts"});

      // Assert
      final saved = { for ( final json in await savedCategories() ) json["id"]: json["value_limit"] };
      final user = await db.collection("users").doc("uid").get();
      expect(saved, {"house": 90000, "food": 10000});
      expect(user.data()?["step_missing"], "accounts");
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().updateUserCategories([category("house")]), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).updateUserCategories([category("house")]), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).updateUserCategories([category("house")]), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.updateUserCategory', () {
    test( 'should update the category of the current month', () async {
      // Arrange
      await seed(categoryJson(id: "house"));

      // Act
      await dataSource.updateUserCategory({"id": "house", "value_spent": 42000});

      // Assert
      final saved = ( await savedCategories() ).single;
      expect(saved["value_spent"], 42000);
      expect(saved["value_limit"], 50000);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().updateUserCategory({"id": "house"}), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).updateUserCategory({"id": "house"}), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when the category has no id', () async {
      await expectLater(dataSource.updateUserCategory({"value_spent": 1}), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'CategoryDataSourceImpl.deleteUserCategory', () {
    test( 'should delete only the informed category of the current month', () async {
      // Arrange
      await seed(categoryJson(id: "house"));
      await seed(categoryJson(id: "food"));

      // Act
      await dataSource.deleteUserCategory("house");

      // Assert
      expect(( await savedCategories() ).map((json) => json["id"]), ["food"]);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().deleteUserCategory("house"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).deleteUserCategory("house"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      await expectLater(failing(StateError("boom")).deleteUserCategory("house"), throwsA(isA<GeneralException>()));
    } );
  } );
}

/// Fixed date so the categories month key does not depend on the real clock (month turn).
class _FixedClock extends AppClock {
  const _FixedClock( this.year, this.month );

  final int year;
  final int month;

  @override
  DateTime now() => DateTime(year, month, 15);
}
