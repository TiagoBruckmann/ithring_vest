import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_dark.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_light.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group( 'AppColorsDark / AppColorsLight', () {
    test( 'should use opaque backgrounds and texts', () {
      // Assert
      for ( final color in <Color>[
        AppColorsDark.primaryBackground, AppColorsDark.primaryText,
        AppColorsLight.primaryBackground, AppColorsLight.primaryText,
        AppColorsDark.cyan, AppColorsLight.cyan,
      ] ) {
        expect( color.a, 1.0 );
      }
    } );

    test( 'should contrast the primary text with the primary background in both themes', () {
      // Assert
      expect( AppColorsDark.primaryText.computeLuminance(), greaterThan( AppColorsDark.primaryBackground.computeLuminance() ) );
      expect( AppColorsLight.primaryText.computeLuminance(), lessThan( AppColorsLight.primaryBackground.computeLuminance() ) );
    } );
  } );
}
