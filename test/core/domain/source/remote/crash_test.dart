import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/remote/crash.dart';

import '../../../../helpers/firebase_platform_mocks.dart';
import '../../../../helpers/plugin_channel_mocks.dart';

void main() {
  late FirebasePlatformMocks firebase;
  late Crash crash;

  setUpAll( () async {
    firebase = await setupFirebasePlatformMocks();
  } );

  setUp( () async {
    setupPluginChannelMocks();
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled( true );
    firebase.clear();
    crash = Crash();
  } );

  Future<void> disableCollection() async {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled( false );
    firebase.clear();
  }

  group( 'Crash.userConnected', () {
    test( 'should set the user identifier when collection is enabled', () async {
      // Act
      await crash.userConnected( 'uid-123' );

      // Assert
      final calls = firebase.callsTo( 'setUserIdentifier' );
      expect( calls, hasLength( 1 ) );
      expect( calls.single.args, ['uid-123'] );
    } );

    test( 'should not set the user identifier when collection is disabled', () async {
      // Arrange
      await disableCollection();

      // Act
      await crash.userConnected( 'uid-123' );

      // Assert
      expect( firebase.callsTo( 'setUserIdentifier' ), isEmpty );
    } );
  } );

  group( 'Crash.onError', () {
    test( 'should record the error, the custom key and an analytics event with only the error key', () async {
      // Act
      crash.onError( 'login_error', error: Exception( 'user@example.com not found' ), stackTrace: StackTrace.empty );
      await pumpEventQueue();

      // Assert
      expect( firebase.callsTo( 'recordError' ), hasLength( 1 ) );
      expect( firebase.callsTo( 'setCustomKey' ).single.args, ['error_message', 'login_error'] );
      expect( firebase.loggedEventNames, ['error_login_error'] );
      expect( firebase.lastEventParameters.values, isNot( contains( contains( 'user@example.com' ) ) ) );
    } );

    test( 'should replace invalid characters of the analytics event name with underscores', () async {
      // Act
      crash.onError( 'auth/user-not.found' );
      await pumpEventQueue();

      // Assert
      expect( firebase.loggedEventNames, ['error_auth_user_not_found'] );
    } );

    test( 'should truncate the analytics event name to 40 characters', () async {
      // Act
      crash.onError( 'a_very_long_error_key_that_exceeds_the_analytics_limit' );
      await pumpEventQueue();

      // Assert
      final name = firebase.loggedEventNames.single;
      expect( name, hasLength( 40 ) );
      expect( name, 'error_a_very_long_error_key_that_exceeds' );
    } );

    test( 'should keep event names with exactly 40 characters', () async {
      // Act ("error_" + 34 characters = 40)
      crash.onError( 'abcdefghijabcdefghijabcdefghijabcd' );
      await pumpEventQueue();

      // Assert
      expect( firebase.loggedEventNames.single, 'error_abcdefghijabcdefghijabcdefghijabcd' );
    } );

    test( 'should only log locally when collection is disabled', () async {
      // Arrange
      await disableCollection();

      // Act
      crash.onError( 'login_error', error: 'error' );
      await pumpEventQueue();

      // Assert
      expect( firebase.calls, isEmpty );
    } );
  } );

  group( 'Crash.log', () {
    late List<FlutterErrorDetails> reported;
    late FlutterExceptionHandler? originalOnError;

    setUp( () {
      reported = [];
      originalOnError = FlutterError.onError;
      FlutterError.onError = reported.add;
    } );

    tearDown( () {
      FlutterError.onError = originalOnError;
    } );

    final exception = PlatformException( code: 'network-error', message: 'firebase_auth', details: 'timeout' );

    test( 'should log the exception to crashlytics and report it to Flutter when collection is enabled', () async {
      // Act
      crash.log( exception );
      await pumpEventQueue();

      // Assert
      expect( firebase.callsTo( 'log' ).single.args, ['network-error - timeout'] );
      expect( firebase.callsTo( 'setCustomKey' ).single.args.first, 'error_message' );
      expect( firebase.loggedEventNames, ['error_network_error'] );
      expect( reported, hasLength( 1 ) );
      expect( reported.single.exception, exception );
      expect( reported.single.library, 'firebase_auth' );
      expect( reported.single.context.toString(), 'timeout' );
    } );

    test( 'should only report it to Flutter when collection is disabled', () async {
      // Arrange
      await disableCollection();

      // Act
      crash.log( exception );
      await pumpEventQueue();

      // Assert
      expect( firebase.calls, isEmpty );
      expect( reported, hasLength( 1 ) );
    } );
  } );
}
