import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Method calls received by the mocks of [setupPluginChannelMocks], grouped by channel name.
class PluginChannelCalls {
  PluginChannelCalls._();

  final Map<String, List<MethodCall>> byChannel = {};

  List<MethodCall> on( String channel ) => byChannel[channel] ?? const [];

  /// Names of the methods invoked on [channel], in order.
  List<String> methods( String channel ) => on( channel ).map( ( call ) => call.method ).toList();

  void clear() => byChannel.clear();
}

/// Channels of the OneSignal SDK used by `NotificationServices`.
const String oneSignalChannel = 'OneSignal';
const String oneSignalDebugChannel = 'OneSignal#debug';
const String oneSignalNotificationsChannel = 'OneSignal#notifications';
const String oneSignalPushSubscriptionChannel = 'OneSignal#pushsubscription';

/// `device_info_plus` method channel (used by `AppEvents` to read the device model).
const String deviceInfoChannel = 'dev.fluttercommunity.plus/device_info';

/// `url_launcher` method channel (used by `SharedUtils.openAppStore`).
const String urlLauncherChannel = 'plugins.flutter.io/url_launcher';

/// Android device returned by the `device_info_plus` mock.
const Map<String, Object?> fakeAndroidDeviceInfo = {
  'version': {
    'baseOS': '',
    'codename': 'REL',
    'incremental': '1',
    'previewSdkInt': 0,
    'release': '14',
    'sdkInt': 34,
    'securityPatch': '2026-01-01',
  },
  'board': 'board',
  'bootloader': 'bootloader',
  'brand': 'brand',
  'device': 'device',
  'display': 'display',
  'fingerprint': 'fingerprint',
  'hardware': 'hardware',
  'host': 'host',
  'id': 'id',
  'manufacturer': 'manufacturer',
  'model': 'Pixel Test',
  'product': 'product',
  'supported32BitAbis': <String>[],
  'supported64BitAbis': <String>[],
  'supportedAbis': <String>[],
  'tags': 'tags',
  'type': 'user',
  'isPhysicalDevice': false,
  'systemFeatures': <String>[],
  'serialNumber': 'unknown',
  'isLowRamDevice': false,
  'physicalRamSize': 4096,
  'availableRamSize': 2048,
};

/// Mocks the native side of the non-Firebase plugins used by the infrastructure wrappers:
/// OneSignal (`NotificationServices`), `device_info_plus` and `package_info_plus` (`AppEvents`)
/// and `url_launcher` (`SharedUtils.openAppStore`). Every call is recorded in the returned
/// [PluginChannelCalls].
///
/// - [pushSubscriptionId]: value returned by `OneSignal#pushSubscriptionId`.
/// - [canLaunchUrl]: value returned by `url_launcher` `canLaunch`.
PluginChannelCalls setupPluginChannelMocks( {
  String? pushSubscriptionId,
  bool canLaunchUrl = true,
} ) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = PluginChannelCalls._();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  PackageInfo.setMockInitialValues(
    appName: 'IthringVest',
    packageName: 'dev.tiagobruckmann.ithring_vest',
    version: '1.0.0',
    buildNumber: '19',
    buildSignature: '',
  );

  void handle( String channel, Object? Function( MethodCall call ) reply ) {
    messenger.setMockMethodCallHandler( MethodChannel( channel ), ( call ) async {
      calls.byChannel.putIfAbsent( channel, () => [] ).add( call );
      return reply( call );
    } );
  }

  handle( oneSignalChannel, ( _ ) => null );
  handle( oneSignalDebugChannel, ( _ ) => null );
  handle( oneSignalNotificationsChannel, ( call ) => ( call.method == 'OneSignal#requestPermission' ) ? true : null );
  handle( oneSignalPushSubscriptionChannel, ( call ) => ( call.method == 'OneSignal#pushSubscriptionId' ) ? pushSubscriptionId : null );
  handle( deviceInfoChannel, ( _ ) => fakeAndroidDeviceInfo );
  handle( urlLauncherChannel, ( call ) => ( call.method == 'canLaunch' ) ? canLaunchUrl : true );

  return calls;
}
