import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// One message sent by a Firebase plugin to the (mocked) native side.
///
/// - [api]: pigeon host api + method, e.g. `FirebaseAnalyticsHostApi.logEvent`.
/// - [args]: decoded arguments (pigeon custom classes are decoded as their raw `List` encoding).
class FirebasePlatformCall {
  const FirebasePlatformCall( this.api, this.args );

  final String api;
  final List<Object?> args;

  @override
  String toString() => 'FirebasePlatformCall($api, $args)';
}

/// Messages recorded by [setupFirebasePlatformMocks], in the order they were sent.
class FirebasePlatformMocks {
  FirebasePlatformMocks._();

  final List<FirebasePlatformCall> calls = [];

  /// Calls whose [FirebasePlatformCall.api] ends with [method] (e.g. `logEvent`, `setCustomKey`).
  List<FirebasePlatformCall> callsTo( String method ) {
    return calls.where( ( call ) => call.api.endsWith( '.$method' ) ).toList();
  }

  /// `eventName` of every `FirebaseAnalyticsHostApi.logEvent` call.
  List<String> get loggedEventNames {
    return callsTo( 'logEvent' )
        .map( ( call ) => ( call.args.first as Map<Object?, Object?>? )?['eventName'] as String? ?? '' )
        .toList();
  }

  /// `parameters` of the last `FirebaseAnalyticsHostApi.logEvent` call.
  Map<Object?, Object?> get lastEventParameters {
    final events = callsTo( 'logEvent' );
    if ( events.isEmpty ) {
      return {};
    }

    final payload = events.last.args.first as Map<Object?, Object?>? ?? {};
    return payload['parameters'] as Map<Object?, Object?>? ?? {};
  }

  void clear() => calls.clear();
}

const String _corePrefix = 'dev.flutter.pigeon.firebase_core_platform_interface';
const String _crashlyticsPrefix = 'dev.flutter.pigeon.firebase_crashlytics_platform_interface.FirebaseCrashlyticsHostApi';
const String _analyticsPrefix = 'dev.flutter.pigeon.firebase_analytics_platform_interface.FirebaseAnalyticsHostApi';
const String _performancePrefix = 'dev.flutter.pigeon.firebase_performance_platform_interface.FirebasePerformanceHostApi';

const List<String> _crashlyticsMethods = [
  'checkForUnsentReports', 'crash', 'deleteUnsentReports', 'didCrashOnPreviousExecution', 'recordError', 'log',
  'sendUnsentReports', 'setCrashlyticsCollectionEnabled', 'setUserIdentifier', 'setCustomKey',
];

const List<String> _analyticsMethods = [
  'logEvent', 'setUserId', 'setUserProperty', 'setAnalyticsCollectionEnabled', 'resetAnalyticsData',
  'setSessionTimeoutDuration', 'setConsent', 'setDefaultEventParameters', 'getAppInstanceId', 'getSessionId',
  'initiateOnDeviceConversionMeasurement', 'logTransaction',
];

const List<String> _performanceMethods = [
  'setPerformanceCollectionEnabled', 'isPerformanceCollectionEnabled', 'startTrace', 'stopTrace',
  'startHttpMetric', 'stopHttpMetric',
];

/// Mocks the native side of Firebase Core, Crashlytics, Analytics and Performance, so code that uses
/// `FirebaseCrashlytics.instance`, `FirebaseAnalytics.instance` and `FirebasePerformance.instance`
/// (the `Crash`, `AppEvents` and `Performance` wrappers, `Session.crash`, `Session.appEvents`...)
/// runs in tests without a device and without the real Firebase.
///
/// It replicates what `setupFirebaseCoreMocks()` of `firebase_core_platform_interface` does (that package
/// is only a transitive dependency, so it can not be imported here): every pigeon channel of those
/// plugins answers with a successful empty reply and the call is recorded in the returned
/// [FirebasePlatformMocks].
///
/// Usage (once per test file, Firebase keeps the default app for the whole isolate):
///
/// ```dart
/// late FirebasePlatformMocks firebase;
///
/// setUpAll( () async {
///   firebase = await setupFirebasePlatformMocks();
/// } );
///
/// setUp( () => firebase.clear() );
/// ```
///
/// - [crashlyticsCollectionEnabled]: initial value of `FirebaseCrashlytics.isCrashlyticsCollectionEnabled`.
///   To change it later in the same file, call
///   `await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled( value )` (the mock echoes the value).
/// - [initializeApp]: when `true` (default), `Firebase.initializeApp()` is awaited here.
Future<FirebasePlatformMocks> setupFirebasePlatformMocks( {
  bool crashlyticsCollectionEnabled = true,
  bool initializeApp = true,
} ) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mocks = FirebasePlatformMocks._();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final pluginConstants = <String, Object?>{
    'plugins.flutter.io/firebase_crashlytics': <String, Object?>{
      'isCrashlyticsCollectionEnabled': crashlyticsCollectionEnabled,
    },
  };

  _PigeonList defaultApp( String name ) {
    return _PigeonList( 130, [
      name,
      const _PigeonList( 129, ['test-api-key', 'test-app-id', 'test-sender-id', 'test-project-id',
        null, null, null, null, null, null, null, null, null, null] ),
      false,
      pluginConstants,
    ] );
  }

  void handle( String channel, Object? Function( List<Object?> args ) reply ) {
    messenger.setMockMessageHandler( channel, ( ByteData? message ) async {
      final decoded = ( message == null ) ? null : _codec.decodeMessage( message );
      final args = ( decoded is List ) ? List<Object?>.from( decoded ) : <Object?>[];
      mocks.calls.add( FirebasePlatformCall( channel.substring( channel.lastIndexOf( '.', channel.lastIndexOf( '.' ) - 1 ) + 1 ), args ) );
      return _codec.encodeMessage( <Object?>[reply( args )] );
    } );
  }

  handle( '$_corePrefix.FirebaseCoreHostApi.initializeCore', ( _ ) => [defaultApp( defaultFirebaseAppName )] );
  handle( '$_corePrefix.FirebaseCoreHostApi.initializeApp', ( args ) => defaultApp( args.first as String? ?? defaultFirebaseAppName ) );
  handle( '$_corePrefix.FirebaseCoreHostApi.optionsFromResource', ( _ ) => defaultApp( defaultFirebaseAppName ).values[1] );
  handle( '$_corePrefix.FirebaseAppHostApi.setAutomaticDataCollectionEnabled', ( _ ) => null );
  handle( '$_corePrefix.FirebaseAppHostApi.setAutomaticResourceManagementEnabled', ( _ ) => null );
  handle( '$_corePrefix.FirebaseAppHostApi.delete', ( _ ) => null );

  for ( final method in _crashlyticsMethods ) {
    handle( '$_crashlyticsPrefix.$method', ( args ) {
      return switch ( method ) {
        'setCrashlyticsCollectionEnabled' => args.isEmpty ? true : args.first,
        'checkForUnsentReports' || 'didCrashOnPreviousExecution' => false,
        _ => null,
      };
    } );
  }

  for ( final method in _analyticsMethods ) {
    handle( '$_analyticsPrefix.$method', ( _ ) => null );
  }

  for ( final method in _performanceMethods ) {
    handle( '$_performancePrefix.$method', ( _ ) {
      return switch ( method ) {
        'isPerformanceCollectionEnabled' => true,
        // Handles of the native trace / http metric (non-null ints in the pigeon api).
        'startTrace' || 'startHttpMetric' => 1,
        _ => null,
      };
    } );
  }

  if ( initializeApp ) {
    await Firebase.initializeApp();
  }

  return mocks;
}

/// A pigeon custom class: written as `type` + the encoded list of its fields.
class _PigeonList {
  const _PigeonList( this.type, this.values );

  final int type;
  final List<Object?> values;
}

/// Standard codec that understands pigeon custom classes generically (type >= 128 followed by a list),
/// which is enough to answer every Firebase host api used by the app.
class _LenientPigeonCodec extends StandardMessageCodec {
  const _LenientPigeonCodec();

  @override
  void writeValue( WriteBuffer buffer, Object? value ) {
    if ( value is _PigeonList ) {
      buffer.putUint8( value.type );
      writeValue( buffer, value.values );
      return;
    }

    super.writeValue( buffer, value );
  }

  @override
  Object? readValueOfType( int type, ReadBuffer buffer ) {
    if ( type >= 128 ) {
      return readValue( buffer );
    }

    return super.readValueOfType( type, buffer );
  }
}

const _codec = _LenientPigeonCodec();
