import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/release_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late ReleaseDataSourceImpl dataSource;

  final clock = FixedClock(releaseNow);

  Future<Map<String, dynamic>?> read( String path ) async => ( await db.doc(path).get() ).data();

  Future<void> seed( String path, Map<String, dynamic> json ) => db.doc(path).set(json);

  ReleaseModel model( ReleaseEntity release ) => ReleaseModel.fromEntity(release);

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () async {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = ReleaseDataSourceImpl(db, utils, clock);

    await seed("accounts/uid/uid/checking", accountJson(id: "checking"));
    await seed("accounts/uid/uid/avenue", accountJson(id: "avenue", amount: 10000));
    await seed("cards/uid/uid/card", cardJson());
    await seed("categories/2026-11/uid/house", categoryJson(id: "house", isEssentialExpense: true));
    await seed("categories/2026-11/uid/salary", categoryJson(id: "salary", isRevenue: true));
  } );

  ReleaseDataSourceImpl unauthorized() => ReleaseDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()), clock);
  ReleaseDataSourceImpl failing( Object error ) => ReleaseDataSourceImpl(failingFirestore(error), utils, clock);

  group( 'ReleaseDataSourceImpl.createRelease', () {
    test( 'should charge the account and the category of an expense and save the release', () async {
      // Act
      await dataSource.createRelease(model(buildRelease()));

      // Assert
      expect(( await read("accounts/uid/uid/checking") )?["amount"], 150050 - 3500);
      final category = await read("categories/2026-11/uid/house");
      expect(category?["value_spent"], 13500);
      // 135,00 of 500,00 = 27% (x100 scale).
      expect(category?["percentage"], 2700);
      expect(category?["updated_at"], isNotNull);
      final release = await read("releases/2026-11/uid/release");
      expect(release?["type"], "expense");
      expect(release?["amount"], 3500);
      expect(release?["category_id"], "house");
      expect(( await read("cards/uid/uid/card") )?["value_spent"], 25000);
    } );

    test( 'should charge the card (not the account) of an expense paid with credit', () async {
      // Act
      await dataSource.createRelease(model(buildRelease(accountId: "", cardId: "card", paymentMethodId: "credit")));

      // Assert
      final card = await read("cards/uid/uid/card");
      expect(card?["value_spent"], 28500);
      // 285,00 of 1.000,00 = 28,5%.
      expect(card?["percentage"], 2850);
      expect(( await read("accounts/uid/uid/checking") )?["amount"], 150050);
      expect(( await read("categories/2026-11/uid/house") )?["value_spent"], 13500);
    } );

    test( 'should credit the account and the revenue category of a revenue', () async {
      // Act
      await dataSource.createRelease(model(buildRelease(type: ReleaseTypeEnum.revenue, categoryId: "salary", paymentMethodId: "", amount: 100000)));

      // Assert
      expect(( await read("accounts/uid/uid/checking") )?["amount"], 250050);
      expect(( await read("categories/2026-11/uid/salary") )?["value_spent"], 110000);
    } );

    test( 'should charge a category in another currency with the converted amount', () async {
      // Arrange: USD 10,00 from "Avenue" in the BRL category "house" = R$ 50,00.
      final release = buildRelease(amount: 1000, coin: usd, accountId: "avenue", categoryAmount: 5000, categoryCoin: brl);

      // Act
      await dataSource.createRelease(model(release));

      // Assert
      expect(( await read("accounts/uid/uid/avenue") )?["amount"], 9000);
      final category = await read("categories/2026-11/uid/house");
      expect(category?["value_spent"], 15000);
      // 150,00 of 500,00 = 30% (x100 scale).
      expect(category?["percentage"], 3000);
      final saved = await read("releases/2026-11/uid/release");
      expect(saved?["amount"], 1000);
      expect(saved?["category_amount"], 5000);
      expect(saved?["category_coin_acronym"], "BRL");
    } );

    test( 'should refuse a release prepared for another currency of the category, writing nothing', () async {
      // Arrange: "house" is in BRL, the release says USD.
      final release = buildRelease(amount: 1000, coin: usd, accountId: "avenue", categoryAmount: 1000, categoryCoin: usd);

      // Act / Assert
      await expectLater(
        dataSource.createRelease(model(release)),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", ReleaseDataSourceImpl.categoryCoinMismatchKey)),
      );
      expect(( await read("accounts/uid/uid/avenue") )?["amount"], 10000);
      expect(( await read("categories/2026-11/uid/house") )?["value_spent"], 10000);
      expect(await read("releases/2026-11/uid/release"), isNull);
    } );

    test( 'should accept a category without currency (the user currency resolved by the form)', () async {
      // Arrange
      await seed("categories/2026-11/uid/legacy", categoryJson(id: "legacy")..["coin_acronym"] = "");

      // Act
      await dataSource.createRelease(model(buildRelease(categoryId: "legacy")));

      // Assert
      expect(( await read("categories/2026-11/uid/legacy") )?["value_spent"], 13500);
    } );

    test( 'should move the amounts of a transfer between currencies without touching categories', () async {
      // Arrange
      final release = buildRelease(
        type: ReleaseTypeEnum.transfer,
        categoryId: "",
        paymentMethodId: "",
        amount: 100000,
        destinationAccountId: "avenue",
        destinationAmount: 19826,
        destinationCoin: usd,
      );

      // Act
      await dataSource.createRelease(model(release));

      // Assert
      expect(( await read("accounts/uid/uid/checking") )?["amount"], 50050);
      expect(( await read("accounts/uid/uid/avenue") )?["amount"], 29826);
      expect(( await read("categories/2026-11/uid/house") )?["value_spent"], 10000);
      final saved = await read("releases/2026-11/uid/release");
      expect(saved?["destination_amount"], 19826);
      expect(saved?["destination_coin_acronym"], "USD");
    } );

    test( 'should use the budget month of the release date', () async {
      // Arrange
      await seed("categories/2026-10/uid/house", categoryJson(id: "house", isEssentialExpense: true));

      // Act
      await dataSource.createRelease(model(buildRelease(date: DateTime(2026, 10, 31, 22))));

      // Assert
      expect(( await read("categories/2026-10/uid/house") )?["value_spent"], 13500);
      expect(( await read("categories/2026-11/uid/house") )?["value_spent"], 10000);
      expect(await read("releases/2026-10/uid/release"), isNotNull);
      expect(await read("releases/2026-11/uid/release"), isNull);
    } );

    test( 'should refuse a category that does not exist in the month of the date', () async {
      // Act / Assert
      await expectLater(
        dataSource.createRelease(model(buildRelease(date: DateTime(2026, 9, 10)))),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", ReleaseDataSourceImpl.categoryNotFoundKey)),
      );
      expect(( await read("accounts/uid/uid/checking") )?["amount"], 150050);
      expect(await read("releases/2026-09/uid/release"), isNull);
    } );

    test( 'should refuse an account that does not exist', () async {
      await expectLater(
        dataSource.createRelease(model(buildRelease(accountId: "missing"))),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", ReleaseDataSourceImpl.accountNotFoundKey)),
      );
    } );

    test( 'should refuse a card that does not exist', () async {
      await expectLater(
        dataSource.createRelease(model(buildRelease(accountId: "", cardId: "missing"))),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", ReleaseDataSourceImpl.cardNotFoundKey)),
      );
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().createRelease(model(buildRelease())), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      // Arrange
      final failingDb = MocktailFirestore();
      when(() => failingDb.runTransaction<void>(any())).thenThrow(firestoreError());

      // Act / Assert
      await expectLater(ReleaseDataSourceImpl(failingDb, utils, clock).createRelease(model(buildRelease())), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      // Arrange
      final failingDb = MocktailFirestore();
      when(() => failingDb.runTransaction<void>(any())).thenThrow(StateError("boom"));

      // Act / Assert
      await expectLater(ReleaseDataSourceImpl(failingDb, utils, clock).createRelease(model(buildRelease())), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'ReleaseDataSourceImpl.getLastReleases', () {
    test( 'should return the most recent releases of the current month, limited', () async {
      // Arrange
      for ( int day = 1; day <= 7; day++ ) {
        final release = model(buildRelease(id: "r$day", date: DateTime(2026, 11, day, 12)));
        await seed("releases/2026-11/uid/r$day", release.toJson());
      }
      await seed("releases/2026-10/uid/old", model(buildRelease(id: "old", date: DateTime(2026, 10, 30))).toJson());

      // Act
      final result = await dataSource.getLastReleases(5);

      // Assert
      expect(result.map((release) => release.id), ["r7", "r6", "r5", "r4", "r3"]);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getLastReleases(5), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getLastReleases(5), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on a corrupted document', () async {
      // Arrange
      await seed("releases/2026-11/uid/broken", {"id": "broken", "date": "2026-11-01T00:00:00.000Z"});

      // Act / Assert
      await expectLater(dataSource.getLastReleases(5), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'ReleaseDataSourceImpl.getMonthReleases', () {
    /// 20 releases in November (two per day from the 1st to the 10th, at the same time) and one in October.
    Future<void> seedMonth() async {
      for ( int day = 1; day <= 10; day++ ) {
        for ( final suffix in ["a", "b"] ) {
          final id = "r${day.toString().padLeft(2, "0")}$suffix";
          await seed("releases/2026-11/uid/$id", model(buildRelease(id: id, date: DateTime(2026, 11, day, 12))).toJson());
        }
      }
      await seed("releases/2026-10/uid/old", model(buildRelease(id: "old", date: DateTime(2026, 10, 30))).toJson());
    }

    test( 'should return the first page of the month, most recent first', () async {
      // Arrange
      await seedMonth();

      // Act
      final result = await dataSource.getMonthReleases(monthKey: "2026-11", limit: 3);

      // Assert: the two releases of the 10th (same date) and one of the 9th.
      expect(result.map((release) => release.id.substring(0, 3)), ["r10", "r10", "r09"]);
    } );

    test( 'should throw GeneralException when the cursor release does not exist', () async {
      // Arrange
      await seedMonth();

      // Act / Assert
      await expectLater(
        dataSource.getMonthReleases(monthKey: "2026-11", limit: 3, startAfter: model(buildRelease(id: "missing"))),
        throwsA(isA<GeneralException>().having((e) => e.message, "message", "toast.error.release_not_found")),
      );
    } );

    test( 'should continue after the last release of the previous page, without skipping or repeating', () async {
      // Arrange
      await seedMonth();
      final ids = <String>[];
      ReleaseModel? last;

      // Act
      while ( true ) {
        final page = await dataSource.getMonthReleases(monthKey: "2026-11", limit: 3, startAfter: last);
        ids.addAll(page.map((release) => release.id));
        if ( page.length < 3 ) {
          break;
        }
        last = page.last;
      }

      // Assert
      expect(ids.length, 20);
      expect(ids.toSet().length, 20);
      expect(ids.map((id) => id.substring(0, 3)).toList(), [
        for ( int day = 10; day >= 1; day-- ) ...List.filled(2, "r${day.toString().padLeft(2, "0")}"),
      ]);
      expect(ids, isNot(contains("old")));
    } );

    test( 'should read only the informed month', () async {
      // Arrange
      await seedMonth();

      // Act
      final result = await dataSource.getMonthReleases(monthKey: "2026-10", limit: 15);

      // Assert
      expect(result.map((release) => release.id), ["old"]);
      expect(await dataSource.getMonthReleases(monthKey: "2026-09", limit: 15), isEmpty);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      await expectLater(unauthorized().getMonthReleases(monthKey: "2026-11", limit: 15), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(failing(firestoreError()).getMonthReleases(monthKey: "2026-11", limit: 15), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException on a corrupted document', () async {
      // Arrange
      await seed("releases/2026-11/uid/broken", {"id": "broken", "date": "2026-11-01T00:00:00.000Z"});

      // Act / Assert
      await expectLater(dataSource.getMonthReleases(monthKey: "2026-11", limit: 15), throwsA(isA<GeneralException>()));
    } );
  } );
}
