import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';

// Channels of the connectivity_plus method channel implementation (used in flutter test).
const _methodChannel = MethodChannel('dev.fluttercommunity.plus/connectivity');
const _eventChannel = EventChannel('dev.fluttercommunity.plus/connectivity_status');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ConnectionMobx store;
  late List<String> checkResult;
  late bool throwOnCheck;
  late int checkCalls;
  MockStreamHandlerEventSink? events;

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp( () {
    checkResult = ["wifi"];
    throwOnCheck = false;
    checkCalls = 0;
    events = null;

    messenger.setMockMethodCallHandler(_methodChannel, ( call ) async {
      checkCalls++;
      if ( throwOnCheck ) {
        throw PlatformException(code: "unavailable");
      }

      return checkResult;
    });
    messenger.setMockStreamHandler(_eventChannel, MockStreamHandler.inline(
      onListen: ( arguments, sink ) {
        events = sink;
      },
    ));

    store = ConnectionMobx();
  } );

  tearDown( () {
    store.cancelListen();
    messenger.setMockMethodCallHandler(_methodChannel, null);
    messenger.setMockStreamHandler(_eventChannel, null);
  } );

  /// Starts listening and simulates a connectivity change event from the platform.
  Future<void> emitChange() async {
    store.listenChangeConnectivityState();
    await pumpEventQueue();
    events?.success(checkResult);
    await pumpEventQueue();
  }

  group( 'ConnectionMobx initial state', () {
    test( 'should start as a valid connection with unknown status', () {
      // Assert
      expect(store.isValidConnection, isTrue);
      expect(store.connectionStatus, ConnectivityResult.none);
    } );

    test( 'should allow cancelling without listening', () {
      // Act / Assert
      expect(() => store.cancelListen(), returnsNormally);
    } );
  } );

  group( 'ConnectionMobx.listenChangeConnectivityState', () {
    test( 'should be a valid connection when the device is on wifi', () async {
      // Arrange
      checkResult = ["wifi"];

      // Act
      await emitChange();

      // Assert
      expect(checkCalls, 1);
      expect(store.connectionStatus, ConnectivityResult.wifi);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should use the last active connection when there is more than one', () async {
      // Arrange
      checkResult = ["mobile", "vpn"];

      // Act
      await emitChange();

      // Assert
      expect(store.connectionStatus, ConnectivityResult.vpn);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should be an invalid connection when the device is offline', () async {
      // Arrange
      checkResult = ["none"];

      // Act
      await emitChange();

      // Assert
      expect(store.connectionStatus, ConnectivityResult.none);
      expect(store.isValidConnection, isFalse);
    } );

    test( 'should recover when the connection comes back', () async {
      // Arrange
      checkResult = ["none"];
      await emitChange();

      // Act
      checkResult = ["ethernet"];
      events?.success(checkResult);
      await pumpEventQueue();

      // Assert
      expect(store.connectionStatus, ConnectivityResult.ethernet);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should keep the current state when the platform check fails', () async {
      // Arrange
      throwOnCheck = true;

      // Act
      await emitChange();

      // Assert
      expect(checkCalls, 1);
      expect(store.connectionStatus, ConnectivityResult.none);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should stop reacting to changes after cancelling', () async {
      // Arrange
      await emitChange();
      store.cancelListen();
      await pumpEventQueue();

      // Act
      checkResult = ["none"];
      events?.success(checkResult);
      await pumpEventQueue();

      // Assert
      expect(checkCalls, 1);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should be a valid connection on wifi while a bluetooth connection is also active', () async {
      // Arrange
      checkResult = ["wifi", "bluetooth"];

      // Act
      await emitChange();

      // Assert
      expect(store.connectionStatus, ConnectivityResult.wifi);
      expect(store.isValidConnection, isTrue);
    } );

    test( 'should not throw when the platform reports an empty connection list', () async {
      // Arrange
      checkResult = [];

      // Act
      await emitChange();

      // Assert
      expect(store.connectionStatus, ConnectivityResult.none);
      expect(store.isValidConnection, isFalse);
    } );
  } );
}
