import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/services/notification_service.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../../helpers/plugin_channel_mocks.dart';

void main() {
  late PluginChannelCalls plugins;
  late NotificationServices notifications;

  setUp( () {
    plugins = setupPluginChannelMocks( pushSubscriptionId: 'player-1' );
    notifications = NotificationServices();
  } );

  group( 'NotificationServices.init', () {
    test( 'should set the verbose log level and request the notification permission', () async {
      // Act
      await notifications.init();

      // Assert
      final debugCall = plugins.on( oneSignalDebugChannel ).single;
      expect( debugCall.method, 'OneSignal#setLogLevel' );
      expect( debugCall.arguments, {'logLevel': OSLogLevel.verbose.index} );

      final permissionCall = plugins.on( oneSignalNotificationsChannel ).single;
      expect( permissionCall.method, 'OneSignal#requestPermission' );
      expect( permissionCall.arguments, {'fallbackToSettings': true} );
    } );
  } );

  group( 'NotificationServices.login / logout', () {
    test( 'should login on OneSignal with the informed external id', () async {
      // Act
      await notifications.login( 'hashed-uid' );

      // Assert
      final call = plugins.on( oneSignalChannel ).single;
      expect( call.method, 'OneSignal#login' );
      expect( call.arguments, {'externalId': 'hashed-uid'} );
    } );

    test( 'should logout from OneSignal', () async {
      // Act
      await notifications.logout();

      // Assert
      expect( plugins.methods( oneSignalChannel ), ['OneSignal#logout'] );
    } );
  } );

  group( 'NotificationServices.getPlayerId', () {
    test( 'should return the current push subscription id', () {
      // Act
      final playerId = notifications.getPlayerId();

      // Assert (the SDK only fills the id after the native lifecycle init, which never runs in tests)
      expect( playerId, OneSignal.User.pushSubscription.id );
    } );
  } );

  group( 'NotificationServices.receiveNotification', () {
    test( 'should register the foreground and the click listeners', () async {
      // Act
      notifications.receiveNotification();
      await pumpEventQueue();

      // Assert
      expect( plugins.methods( oneSignalNotificationsChannel ), contains( 'OneSignal#addNativeClickListener' ) );
    } );
  } );
}
