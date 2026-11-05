import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/app_images.dart';

void main() {
  group( 'AppImages', () {
    final paths = {
      'logo': AppImages.logo,
      'logoAndTitleDarkMode': AppImages.logoAndTitleDarkMode,
      'logoAndTitleLightMode': AppImages.logoAndTitleLightMode,
      'presentationDarkMode': AppImages.presentationDarkMode,
      'presentationLightMode': AppImages.presentationLightMode,
    };

    for ( final entry in paths.entries ) {
      test( 'should point ${entry.key} to an existing asset', () {
        // Assert
        expect( entry.value, startsWith( 'assets/img/' ) );
        expect( File( entry.value ).existsSync(), isTrue, reason: entry.value );
      } );
    }
  } );
}
