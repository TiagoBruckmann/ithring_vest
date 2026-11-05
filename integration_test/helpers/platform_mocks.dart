import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
// Official firebase_core test helper (dev_dependency): initializes Firebase without native code or network.
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';

const _secureStorageChannel = MethodChannel( "plugins.it_nomads.com/flutter_secure_storage" );

/// In-memory replacement for flutter_secure_storage (used by `Session.localStorage`).
/// Returns the backing map, so tests can seed and assert what was stored.
Map<String, String> mockSecureStorage( [ Map<String, String>? initial ] ) {
  final storage = <String, String>{ ...?initial };

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_secureStorageChannel, ( call ) async {
    final args = ( call.arguments as Map<Object?, Object?>? ) ?? {};
    final key = args["key"] as String?;

    switch ( call.method ) {
      case "read":
        return storage[key];
      case "write":
        if ( key != null ) {
          storage[key] = args["value"] as String? ?? "";
        }
        return null;
      case "delete":
        storage.remove(key);
        return null;
      case "containsKey":
        return storage.containsKey(key);
      case "readAll":
        return storage;
      case "deleteAll":
        storage.clear();
        return null;
    }

    return null;
  });

  return storage;
}

/// Answers the firebase_core pigeon channel with a fake default app, with Crashlytics collection
/// disabled. `Session.crash` (used by `UserMobx.setUser`) then works without the native SDK and
/// never sends anything.
class _FakeFirebaseCoreHostApi implements TestFirebaseCoreHostApi {

  static final _options = CoreFirebaseOptions(
    apiKey: "fake-api-key",
    appId: "fake-app-id",
    messagingSenderId: "fake-sender-id",
    projectId: "fake-project-id",
  );

  static CoreInitializeResponse _response( String name ) {
    return CoreInitializeResponse(
      name: name,
      options: _options,
      pluginConstants: {
        "plugins.flutter.io/firebase_crashlytics": {
          "isCrashlyticsCollectionEnabled": false,
        },
      },
    );
  }

  @override
  Future<CoreInitializeResponse> initializeApp( String appName, CoreFirebaseOptions initializeAppRequest ) async => _response(appName);

  @override
  Future<List<CoreInitializeResponse>> initializeCore() async => [_response(defaultFirebaseAppName)];

  @override
  Future<CoreFirebaseOptions> optionsFromResource() async => _options;

}

Future<void> mockFirebaseCore() async {
  TestFirebaseCoreHostApi.setUp(_FakeFirebaseCoreHostApi());
  await Firebase.initializeApp();
}

/// When running on the host (`flutter test`), the default test font (Ahem) draws every glyph as a
/// wide square and real layouts overflow. Registers the Roboto and Material Icons fonts shipped
/// with the Flutter SDK under the families used by the theme (same as test/flutter_test_config.dart).
/// On a device FLUTTER_ROOT does not exist and nothing is done.
Future<void> loadSdkFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;

  final flutterRoot = Platform.environment["FLUTTER_ROOT"];
  if ( flutterRoot == null ) {
    return;
  }

  final fontsDir = "$flutterRoot/bin/cache/artifacts/material_fonts";
  final regular = File( "$fontsDir/Roboto-Regular.ttf" );
  final bold = File( "$fontsDir/Roboto-Bold.ttf" );
  final icons = File( "$fontsDir/MaterialIcons-Regular.otf" );
  if ( !regular.existsSync() ) {
    return;
  }

  final families = <String>{ "Roboto" };
  for ( final theme in [Themes.lightTheme, Themes.darkTheme] ) {
    final textTheme = theme.textTheme;
    for ( final style in [
      textTheme.displayLarge, textTheme.displayMedium, textTheme.displaySmall,
      textTheme.headlineLarge, textTheme.headlineMedium, textTheme.headlineSmall,
      textTheme.titleLarge, textTheme.titleMedium, textTheme.titleSmall,
      textTheme.bodyLarge, textTheme.bodyMedium, textTheme.bodySmall,
      textTheme.labelLarge, textTheme.labelMedium, textTheme.labelSmall,
    ] ) {
      final family = style?.fontFamily;
      if ( family != null ) {
        families.add(family);
      }
    }
  }

  for ( final family in families ) {
    final loader = FontLoader( family )
      ..addFont( _bytes( regular ) );
    if ( bold.existsSync() ) {
      loader.addFont( _bytes( bold ) );
    }
    await loader.load();
  }

  if ( icons.existsSync() ) {
    await ( FontLoader( "MaterialIcons" )..addFont( _bytes( icons ) ) ).load();
  }
}

Future<ByteData> _bytes( File file ) async => ByteData.sublistView( await file.readAsBytes() );
