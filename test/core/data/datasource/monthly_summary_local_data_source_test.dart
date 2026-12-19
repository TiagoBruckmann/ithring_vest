import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/monthly_summary_local_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/secure_storage_mock.dart';

void main() {
  late MocktailFirebaseUtils utils;
  late Map<String, String> storage;
  late MonthlySummaryLocalDataSourceImpl dataSource;

  const key = MonthlySummaryLocalDataSourceImpl.storageKey;

  MonthlySummaryModel summary( String monthKey, { int revenue = 1000000 } ) {
    return MonthlySummaryModel(
      monthKey: monthKey,
      revenue: revenue,
      essentialSpent: 450000,
      nonEssentialSpent: 250050,
      coinAcronym: "BRL",
    );
  }

  String cache( String uid, List<MonthlySummaryModel> months ) {
    return jsonEncode({"version": MonthlySummaryLocalDataSourceImpl.schemaVersion, "uid": uid, "months": months.map((month) => month.toJson()).toList()});
  }

  void signedIn( [String uid = "uid"] ) {
    when(() => utils.validateUser(any())).thenReturn(uid);
  }

  void signedOut() {
    when(() => utils.validateUser(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));
  }

  setUpAll( () async {
    await setupFirebasePlatformMocks(crashlyticsCollectionEnabled: false);
  } );

  setUp( () {
    storage = mockSecureStorage();
    utils = MocktailFirebaseUtils();
    dataSource = MonthlySummaryLocalDataSourceImpl(const FlutterSecureStorage(), utils);
    signedIn();
  } );

  group( 'MonthlySummaryLocalDataSourceImpl.getSummaries', () {
    test( 'should return an empty list when nothing is cached', () async {
      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
    } );

    test( 'should return an empty list when the cached value is blank', () async {
      // Arrange
      storage[key] = "  ";

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
    } );

    test( 'should read the months cached by the signed in user', () async {
      // Arrange
      storage[key] = cache("uid", [summary("2026-04"), summary("2026-05")]);

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, [summary("2026-04"), summary("2026-05")]);
      verify(() => utils.validateUser(MonthlySummaryLocalDataSourceImpl.moduleName)).called(1);
    } );

    test( 'should ignore a cache saved by another user', () async {
      // Arrange
      storage[key] = cache("other", [summary("2026-04")]);

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
    } );

    test( 'should discard a cache saved in an older format (before the investments) and delete it', () async {
      // Arrange
      final old = summary("2026-04").toJson()..remove("investments");
      storage[key] = jsonEncode({"uid": "uid", "months": [old]});

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should discard a cache saved in another version and delete it', () async {
      // Arrange
      storage[key] = jsonEncode({"version": MonthlySummaryLocalDataSourceImpl.schemaVersion + 1, "uid": "uid", "months": [summary("2026-04").toJson()]});

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should discard a cache of version 2 (before the financial health fields)', () async {
      // Arrange
      final old = summary("2026-04").toJson()
        ..remove("categories_count")
        ..remove("categories_with_limit")
        ..remove("categories_within_limit")
        ..remove("has_releases");
      storage[key] = jsonEncode({"version": 2, "uid": "uid", "months": [old]});

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(MonthlySummaryLocalDataSourceImpl.schemaVersion, 3);
      expect(result, isEmpty);
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should keep the financial health fields of the cached months', () async {
      // Arrange
      const month = MonthlySummaryModel(
        monthKey: "2026-04",
        revenue: 100000,
        essentialSpent: 0,
        nonEssentialSpent: 0,
        coinAcronym: "BRL",
        categoriesCount: 3,
        categoriesWithLimit: 2,
        categoriesWithinLimit: 1,
        hasReleases: true,
      );
      storage[key] = cache("uid", [month]);

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result.single.props, month.props);
    } );

    test( 'should discard a corrupted cache and delete it', () async {
      // Arrange
      storage[key] = "{not json";

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should discard a cache with an invalid month and delete it', () async {
      // Arrange
      storage[key] = jsonEncode({"version": MonthlySummaryLocalDataSourceImpl.schemaVersion, "uid": "uid", "months": [{"month_key": "2026-04"}]});

      // Act
      final result = await dataSource.getSummaries();

      // Assert
      expect(result, isEmpty);
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should return an empty list even when the corrupted cache can not be deleted', () async {
      // Arrange
      final secure = MocktailSecureStorage();
      when(() => secure.read(key: any(named: "key"))).thenThrow(PlatformException(code: "read"));
      when(() => secure.delete(key: any(named: "key"))).thenThrow(PlatformException(code: "delete"));
      final failing = MonthlySummaryLocalDataSourceImpl(secure, utils);

      // Act
      final result = await failing.getSummaries();

      // Assert
      expect(result, isEmpty);
      verify(() => secure.delete(key: key)).called(1);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      // Arrange
      signedOut();
      storage[key] = cache("uid", [summary("2026-04")]);

      // Act / Assert
      await expectLater(dataSource.getSummaries(), throwsA(isA<UnauthorizedException>()));
      expect(storage.containsKey(key), isTrue);
    } );
  } );

  group( 'MonthlySummaryLocalDataSourceImpl.saveSummaries', () {
    test( 'should replace the cache with the months of the signed in user', () async {
      // Arrange
      storage[key] = cache("other", [summary("2025-01")]);

      // Act
      await dataSource.saveSummaries([summary("2026-04"), summary("2026-05")]);

      // Assert
      expect(storage[key], cache("uid", [summary("2026-04"), summary("2026-05")]));
      expect(await dataSource.getSummaries(), [summary("2026-04"), summary("2026-05")]);
    } );

    test( 'should rethrow UnauthorizedException without writing', () async {
      // Arrange
      signedOut();

      // Act / Assert
      await expectLater(dataSource.saveSummaries([summary("2026-04")]), throwsA(isA<UnauthorizedException>()));
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should throw GeneralException when the storage can not write', () async {
      // Arrange
      final secure = MocktailSecureStorage();
      when(() => secure.write(key: any(named: "key"), value: any(named: "value"))).thenThrow(PlatformException(code: "write"));
      final failing = MonthlySummaryLocalDataSourceImpl(secure, utils);

      // Act / Assert
      await expectLater(failing.saveSummaries([summary("2026-04")]), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'MonthlySummaryLocalDataSourceImpl.deleteMonth', () {
    test( 'should remove only the informed month', () async {
      // Arrange
      storage[key] = cache("uid", [summary("2026-03"), summary("2026-04"), summary("2026-05")]);

      // Act
      await dataSource.deleteMonth("2026-04");

      // Assert
      expect(storage[key], cache("uid", [summary("2026-03"), summary("2026-05")]));
    } );

    test( 'should not write when the month is not cached', () async {
      // Arrange
      final secure = MocktailSecureStorage();
      when(() => secure.read(key: any(named: "key"))).thenAnswer((_) async => cache("uid", [summary("2026-03")]));
      final mocked = MonthlySummaryLocalDataSourceImpl(secure, utils);

      // Act
      await mocked.deleteMonth("2026-04");

      // Assert
      verifyNever(() => secure.write(key: any(named: "key"), value: any(named: "value")));
    } );

    test( 'should do nothing when the cache is empty', () async {
      // Act
      await dataSource.deleteMonth("2026-04");

      // Assert
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      // Arrange
      signedOut();
      storage[key] = cache("uid", [summary("2026-04")]);

      // Act / Assert
      await expectLater(dataSource.deleteMonth("2026-04"), throwsA(isA<UnauthorizedException>()));
      expect(storage[key], cache("uid", [summary("2026-04")]));
    } );

    test( 'should throw GeneralException when the storage can not write', () async {
      // Arrange
      final secure = MocktailSecureStorage();
      when(() => secure.read(key: any(named: "key"))).thenAnswer((_) async => cache("uid", [summary("2026-04")]));
      when(() => secure.write(key: any(named: "key"), value: any(named: "value"))).thenThrow(PlatformException(code: "write"));
      final failing = MonthlySummaryLocalDataSourceImpl(secure, utils);

      // Act / Assert
      await expectLater(failing.deleteMonth("2026-04"), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'MonthlySummaryLocalDataSourceImpl.clear', () {
    test( 'should delete the cache of any user', () async {
      // Arrange
      signedOut();
      storage[key] = cache("other", [summary("2026-04")]);
      storage["login_email"] = "murtagh@example.com";

      // Act
      await dataSource.clear();

      // Assert
      expect(storage.containsKey(key), isFalse);
      expect(storage["login_email"], "murtagh@example.com");
    } );

    test( 'should throw GeneralException when the storage can not delete', () async {
      // Arrange
      final secure = MocktailSecureStorage();
      when(() => secure.delete(key: any(named: "key"))).thenThrow(PlatformException(code: "delete"));
      final failing = MonthlySummaryLocalDataSourceImpl(secure, utils);

      // Act / Assert
      await expectLater(failing.clear(), throwsA(isA<GeneralException>()));
    } );
  } );
}
