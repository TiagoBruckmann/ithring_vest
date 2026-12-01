import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/remote/performance.dart';

import '../../../../helpers/firebase_platform_mocks.dart';
import '../../../../helpers/plugin_channel_mocks.dart';

void main() {
  late FirebasePlatformMocks firebase;

  setUpAll( () async {
    firebase = await setupFirebasePlatformMocks();
  } );

  setUp( () {
    setupPluginChannelMocks();
    firebase.clear();
  } );

  group( 'Performance.newHttpMetric', () {
    test( 'should create the http metric and log the request event with the url', () async {
      // Arrange
      final performance = Performance();

      // Act
      final metric = performance.newHttpMetric( 'https://economia.awesomeapi.com.br/json/last/USD-BRL', HttpMethod.Get );
      await pumpEventQueue();

      // Assert
      expect( metric, isA<HttpMetric>() );
      expect( firebase.loggedEventNames, ['http_request_Get'] );
      expect( firebase.lastEventParameters['data'], 'https://economia.awesomeapi.com.br/json/last/USD-BRL' );
    } );

    test(
      'should log the request event with a valid analytics name (letters, numbers and "_")',
      () async {
        // Act
        Performance().newHttpMetric( 'https://economia.awesomeapi.com.br/json/last/USD-BRL', HttpMethod.Get );
        await pumpEventQueue();

        // Assert
        expect( firebase.loggedEventNames.single, matches( RegExp( r'^[A-Za-z][A-Za-z0-9_]{0,39}$' ) ) );
      },
    );
  } );
}
