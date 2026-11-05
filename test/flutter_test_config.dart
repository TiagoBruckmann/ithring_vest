import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';

/// Runs before every test file (flutter_test convention).
///
/// The default test font (Ahem) draws every glyph as a wide square, which makes real layouts
/// overflow and goldens unreadable. Here the Roboto and Material Icons fonts shipped with the
/// Flutter SDK are registered under the font families used by the app theme (GoogleFonts.figtree
/// variants), so widget tests lay out like the real app and goldens show readable text.
Future<void> testExecutable( FutureOr<void> Function() testMain ) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  await _loadSdkFonts();

  await testMain();
}

Future<void> _loadSdkFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if ( flutterRoot == null ) {
    return;
  }

  final fontsDir = '$flutterRoot/bin/cache/artifacts/material_fonts';
  final regular = File( '$fontsDir/Roboto-Regular.ttf' );
  final bold = File( '$fontsDir/Roboto-Bold.ttf' );
  final icons = File( '$fontsDir/MaterialIcons-Regular.otf' );
  if ( !regular.existsSync() ) {
    return;
  }

  final families = <String>{ 'Roboto' };
  for ( final theme in [Themes.lightTheme, Themes.darkTheme] ) {
    final textTheme = theme.textTheme;
    for ( final style in [
      textTheme.displayLarge, textTheme.displayMedium, textTheme.displaySmall,
      textTheme.headlineLarge, textTheme.headlineMedium, textTheme.headlineSmall,
      textTheme.titleLarge, textTheme.titleMedium, textTheme.titleSmall,
      textTheme.bodyLarge, textTheme.bodyMedium, textTheme.bodySmall,
      textTheme.labelLarge, textTheme.labelMedium, textTheme.labelSmall,
      theme.appBarTheme.titleTextStyle, theme.appBarTheme.toolbarTextStyle,
    ] ) {
      final family = style?.fontFamily;
      if ( family != null ) {
        families.add( family );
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
    await ( FontLoader( 'MaterialIcons' )..addFont( _bytes( icons ) ) ).load();
  }

  await _loadFontAwesome();
}

/// font_awesome_flutter declares its fonts in its own pubspec, so they are in the test asset bundle
/// under `packages/font_awesome_flutter/...`; they still need to be registered to render.
Future<void> _loadFontAwesome() async {
  const fonts = {
    'packages/font_awesome_flutter/FontAwesomeSolid': 'Font-Awesome-7-Free-Solid-900.otf',
    'packages/font_awesome_flutter/FontAwesomeRegular': 'Font-Awesome-7-Free-Regular-400.otf',
    'packages/font_awesome_flutter/FontAwesomeBrands': 'Font-Awesome-7-Brands-Regular-400.otf',
  };

  for ( final entry in fonts.entries ) {
    try {
      final data = rootBundle.load( 'packages/font_awesome_flutter/lib/fonts/${entry.value}' );
      await ( FontLoader( entry.key )..addFont( data ) ).load();
    } on FlutterError {
      // Font file renamed in a new package version: icons fall back to boxes, tests still run.
    }
  }
}

Future<ByteData> _bytes( File file ) async => ByteData.sublistView( await file.readAsBytes() );
