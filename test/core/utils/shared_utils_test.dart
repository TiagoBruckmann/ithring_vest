import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/utils/shared_utils.dart';

import '../../helpers/firebase_platform_mocks.dart';
import '../../helpers/plugin_channel_mocks.dart';

void main() {
  late SharedUtils utils;
  late FirebasePlatformMocks firebase;

  setUpAll( () async {
    firebase = await setupFirebasePlatformMocks();
  } );

  setUp( () {
    firebase.clear();
    utils = SharedUtils();
  } );

  group( 'SharedUtils.getRandomString', () {
    test( 'should generate a string with the informed length using only letters and digits', () {
      // Act
      final value = utils.getRandomString( 32 );

      // Assert
      expect( value, hasLength( 32 ) );
      expect( value, matches( RegExp( r'^[A-Za-z0-9]+$' ) ) );
    } );

    test( 'should return an empty string for length zero', () {
      // Assert
      expect( utils.getRandomString( 0 ), '' );
    } );
  } );

  group( 'SharedUtils.parseNumberLessThan10', () {
    test( 'should pad numbers lower than 10 with a zero', () {
      // Assert
      expect( utils.parseNumberLessThan10( 0 ), '00' );
      expect( utils.parseNumberLessThan10( 9 ), '09' );
    } );

    test( 'should keep numbers from 10 on', () {
      // Assert
      expect( utils.parseNumberLessThan10( 10 ), '10' );
      expect( utils.parseNumberLessThan10( 123 ), '123' );
    } );
  } );

  group( 'SharedUtils.removeAllCharacters', () {
    test( 'should keep only letters and digits', () {
      // Assert
      expect( utils.removeAllCharacters( '123.456.789-09' ), '12345678909' );
      expect( utils.removeAllCharacters( r'R$ 1.000,50' ), 'R100050' );
    } );
  } );

  group( 'SharedUtils.openAppStore', () {
    test( 'should open the Play Store page of the app externally when it can be launched', () async {
      // Arrange
      final plugins = setupPluginChannelMocks();

      // Act
      await utils.openAppStore();

      // Assert
      final calls = plugins.on( urlLauncherChannel );
      expect( calls.map( ( call ) => call.method ), ['canLaunch', 'launch'] );
      final args = calls.last.arguments as Map<Object?, Object?>;
      expect( args['url'], 'https://play.google.com/store/apps/details?id=dev.tiagobruckmann.ithring_vest' );
      expect( firebase.callsTo( 'recordError' ), isEmpty );
    } );

    test( 'should report the error to crashlytics when the store can not be launched', () async {
      // Arrange
      final plugins = setupPluginChannelMocks( canLaunchUrl: false );

      // Act
      await utils.openAppStore();
      await pumpEventQueue();

      // Assert
      expect( plugins.methods( urlLauncherChannel ), ['canLaunch'] );
      expect( firebase.callsTo( 'recordError' ), hasLength( 1 ) );
      expect( firebase.loggedEventNames, ['error_openAppStore'] );
    } );
  } );
}
