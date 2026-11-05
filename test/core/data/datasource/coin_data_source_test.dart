import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/coin_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late CoinDataSourceImpl dataSource;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    dataSource = CoinDataSourceImpl(db);
  } );

  group( 'CoinDataSourceImpl.getCoins', () {
    test( 'should return the coins ordered BRL, USD, GBP, EUR and then the others', () async {
      // Arrange
      for ( final acronym in ["JPY", "EUR", "GBP", "USD", "BRL"] ) {
        await db.collection("coins").doc(acronym).set(coinJson(acronym, decimalPlaces: ( acronym == "JPY" ) ? 0 : 2));
      }

      // Act
      final result = await dataSource.getCoins();

      // Assert
      expect(result.map((coin) => coin.acronym), ["BRL", "USD", "GBP", "EUR", "JPY"]);
      expect(result.last.decimalPlaces, 0);
    } );

    test( 'should throw ServerExceptions when Firestore fails', () async {
      await expectLater(CoinDataSourceImpl(failingFirestore(firestoreError())).getCoins(), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw GeneralException when a coin document is corrupted', () async {
      // Arrange
      await db.collection("coins").doc("BRL").set({"acronym": "BRL"});

      // Act / Assert
      await expectLater(dataSource.getCoins(), throwsA(isA<GeneralException>()));
    } );
  } );
}
