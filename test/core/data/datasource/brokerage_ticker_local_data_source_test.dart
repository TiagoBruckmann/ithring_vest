import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_ticker_local_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/secure_storage_mock.dart';

void main() {
  late MocktailFirebaseUtils utils;
  late Map<String, String> storage;
  late BrokerageTickerLocalDataSourceImpl dataSource;

  const key = BrokerageTickerLocalDataSourceImpl.storageKey;

  setUp( () {
    storage = mockSecureStorage();
    utils = MocktailFirebaseUtils();
    dataSource = BrokerageTickerLocalDataSourceImpl(const FlutterSecureStorage(), utils);
    when(() => utils.validateUser(any())).thenReturn("uid");
  } );

  group( 'BrokerageTickerLocalDataSourceImpl', () {
    test( 'should return no ticker when nothing was saved', () async {
      expect(await dataSource.getTickers(), isEmpty);

      storage[key] = " ";
      expect(await dataSource.getTickers(), isEmpty);
    } );

    test( 'should save the tickers of the user, keeping the previous ones', () async {
      // Act
      await dataSource.saveTickers({"PETROBRAS PN N2": "PETR3"});
      await dataSource.saveTickers({"PETROBRAS PN N2": "PETR4", "VALE ON NM": "VALE3"});

      // Assert
      expect(await dataSource.getTickers(), {"PETROBRAS PN N2": "PETR4", "VALE ON NM": "VALE3"});
      expect(( jsonDecode(storage[key] ?? "") as Map<String, dynamic> )["uid"], "uid");
    } );

    test( 'should ignore the tickers of another user and a value that cannot be read', () async {
      storage[key] = jsonEncode({"uid": "other", "tickers": {"A": "B"}});
      expect(await dataSource.getTickers(), isEmpty);

      storage[key] = "{not json";
      expect(await dataSource.getTickers(), isEmpty);

      storage[key] = jsonEncode({"uid": "uid", "tickers": [1]});
      expect(await dataSource.getTickers(), isEmpty);
    } );

    test( 'should clear the tickers', () async {
      // Arrange
      storage[key] = jsonEncode({"uid": "uid", "tickers": {"A": "B"}});

      // Act
      await dataSource.clear();

      // Assert
      expect(storage.containsKey(key), isFalse);
    } );

    test( 'should require a signed in user', () async {
      // Arrange
      when(() => utils.validateUser(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      // Act / Assert
      await expectLater(dataSource.getTickers(), throwsA(isA<UnauthorizedException>()));
      await expectLater(dataSource.saveTickers({"A": "B"}), throwsA(isA<UnauthorizedException>()));
    } );
  } );
}
