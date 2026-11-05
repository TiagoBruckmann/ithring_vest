import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/remote/app_events.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';
import 'package:new_version_plus/model/version_status.dart';
import 'package:new_version_plus/new_version_plus.dart';

import '../../../../helpers/firebase_platform_mocks.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/plugin_channel_mocks.dart';

void main() {
  late FirebasePlatformMocks firebase;
  late PluginChannelCalls plugins;
  late AppEvents appEvents;

  setUpAll( () async {
    firebase = await setupFirebasePlatformMocks();
  } );

  setUp( () {
    plugins = setupPluginChannelMocks();
    firebase.clear();
    Session.user = buildUser( id: 'uid-123' );
    appEvents = AppEvents();
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  group( 'AppEvents.sendScreen', () {
    test( 'should log a screen_view event with the informed params', () async {
      // Act
      await appEvents.sendScreen( 'wallet', params: 'tab=accounts' );

      // Assert
      expect( firebase.loggedEventNames, ['screen_view'] );
      expect( firebase.lastEventParameters['screen_name'], 'wallet' );
      expect( firebase.lastEventParameters['params'], 'tab=accounts' );
    } );

    test( 'should send empty params when none is informed', () async {
      // Act
      await appEvents.sendScreen( 'dashboard' );

      // Assert
      expect( firebase.lastEventParameters['params'], '' );
    } );
  } );

  group( 'AppEvents shared events', () {
    test( 'should log the success event with device params and only the uid as identifier', () async {
      // Act
      await appEvents.sharedSuccessEvent( 'login_success', 'ok' );

      // Assert
      expect( firebase.loggedEventNames, ['login_success'] );
      expect( firebase.lastEventParameters, {
        'success': 'ok',
        'platform': 'Android',
        'device': 'Pixel Test',
        'device_version': '14',
        'user_identifier': 'uid-123',
      } );
    } );

    test( 'should never send the user e-mail or name in the event params (PII)', () async {
      // Act
      await appEvents.sharedEvent( 'open_wallet' );

      // Assert
      final values = firebase.lastEventParameters.values;
      expect( values, isNot( contains( Session.user.email ) ) );
      expect( values, isNot( contains( Session.user.name ) ) );
    } );

    test( 'should log the error event with the error key', () async {
      // Act
      await appEvents.sharedErrorEvent( 'login_error', 'error_invalid_credentials' );

      // Assert
      expect( firebase.loggedEventNames, ['login_error'] );
      expect( firebase.lastEventParameters['error'], 'error_invalid_credentials' );
    } );

    test( 'should log an event without custom params', () async {
      // Act
      await appEvents.sharedEvent( 'logout' );

      // Assert
      expect( firebase.loggedEventNames, ['logout'] );
      expect( firebase.lastEventParameters.keys, unorderedEquals( ['platform', 'device', 'device_version', 'user_identifier'] ) );
    } );

    test( 'should log the string param as data', () async {
      // Act
      await appEvents.sharedEventString( 'http_request', '/quotes' );

      // Assert
      expect( firebase.lastEventParameters['data'], '/quotes' );
    } );

    test( 'should read the device data only once per instance', () async {
      // Act
      await appEvents.sharedEvent( 'first' );
      await appEvents.sharedEvent( 'second' );

      // Assert
      expect( firebase.loggedEventNames, ['first', 'second'] );
      expect( plugins.methods( deviceInfoChannel ), ['getDeviceInfo'] );
    } );
  } );

  group( 'AppEvents.login', () {
    test( 'should log a sign_up event with the login method', () async {
      // Act
      await appEvents.login( 'email', {'origin': 'login_page'} );

      // Assert
      expect( firebase.loggedEventNames, ['sign_up'] );
      expect( firebase.lastEventParameters['method'], 'email' );
      expect( firebase.lastEventParameters['origin'], 'login_page' );
    } );
  } );

  group( 'AppEvents device params with injected dependencies', () {
    late _MockNewVersionPlus versionPlus;
    late _MockDeviceInfoPlugin deviceInfo;

    setUp( () {
      versionPlus = _MockNewVersionPlus();
      deviceInfo = _MockDeviceInfoPlugin();
    } );

    tearDown( () {
      debugDefaultTargetPlatformOverride = null;
    } );

    test( 'should send the local app version when the version status is available', () async {
      // Arrange
      final status = _MockVersionStatus();
      when( () => status.localVersion ).thenReturn( '1.2.3' );
      when( () => versionPlus.getVersionStatus() ).thenAnswer( ( _ ) async => status );
      when( () => deviceInfo.androidInfo ).thenAnswer( ( _ ) async => _androidInfo() );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      // Act
      await AppEvents( versionPlus: versionPlus, deviceInfo: deviceInfo ).sharedEvent( 'open_app' );

      // Assert
      expect( firebase.lastEventParameters['app_version'], '1.2.3' );
      expect( firebase.lastEventParameters['platform'], 'Android' );
    } );

    test( 'should read the iOS device data when running on iOS', () async {
      // Arrange
      final ios = _MockIosDeviceInfo();
      when( () => ios.model ).thenReturn( 'iPhone' );
      when( () => ios.systemVersion ).thenReturn( '18.1' );
      when( () => versionPlus.getVersionStatus() ).thenAnswer( ( _ ) async => null );
      when( () => deviceInfo.iosInfo ).thenAnswer( ( _ ) async => ios );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      // Act
      await AppEvents( versionPlus: versionPlus, deviceInfo: deviceInfo ).sharedEvent( 'open_app' );

      // Assert
      expect( firebase.lastEventParameters['platform'], 'IOS' );
      expect( firebase.lastEventParameters['device'], 'iPhone' );
      expect( firebase.lastEventParameters['device_version'], '18.1' );
      expect( firebase.lastEventParameters.containsKey( 'app_version' ), isFalse );
      verifyNever( () => deviceInfo.androidInfo );
    } );
  } );
}

class _MockNewVersionPlus extends Mock implements NewVersionPlus {}

class _MockVersionStatus extends Mock implements VersionStatus {}

class _MockDeviceInfoPlugin extends Mock implements DeviceInfoPlugin {}

class _MockIosDeviceInfo extends Mock implements IosDeviceInfo {}

class _MockAndroidDeviceInfo extends Mock implements AndroidDeviceInfo {}

class _MockAndroidBuildVersion extends Mock implements AndroidBuildVersion {}

AndroidDeviceInfo _androidInfo() {
  final info = _MockAndroidDeviceInfo();
  final version = _MockAndroidBuildVersion();
  when( () => version.release ).thenReturn( '14' );
  when( () => info.model ).thenReturn( 'Pixel Test' );
  when( () => info.version ).thenReturn( version );
  return info;
}
