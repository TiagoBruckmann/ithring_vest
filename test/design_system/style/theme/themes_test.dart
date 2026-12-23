import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_dark.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_light.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const selected = {WidgetState.selected};
  const unselected = <WidgetState>{};

  group( 'Themes.darkTheme', () {
    final theme = Themes.darkTheme;

    test( 'should be a dark Material 3 theme with the dark semantic colors', () {
      // Assert
      expect( theme.brightness, Brightness.dark );
      expect( theme.useMaterial3, isTrue );
      expect( theme.colorScheme.primary, AppColorsDark.primaryGreen );
      expect( theme.extension<AppSemanticColors>(), AppSemanticColors.dark );
    } );

    test( 'should resolve the switch colors by selection', () {
      // Arrange
      final switchTheme = theme.switchTheme;

      // Assert
      expect( switchTheme.thumbColor?.resolve( selected ), AppColorsDark.primaryGreen );
      expect( switchTheme.thumbColor?.resolve( unselected ), AppColorsDark.unableText );
      expect( switchTheme.trackColor?.resolve( selected ), AppColorsDark.primaryGreen.withValues( alpha: 0.35 ) );
      expect( switchTheme.trackColor?.resolve( unselected ), AppColorsDark.secondaryBackground );
    } );

    test( 'should resolve the checkbox colors by selection', () {
      // Arrange
      final checkboxTheme = theme.checkboxTheme;

      // Assert
      expect( checkboxTheme.fillColor?.resolve( selected ), AppColorsDark.primaryGreen );
      expect( checkboxTheme.fillColor?.resolve( unselected ), Colors.transparent );
      expect( checkboxTheme.checkColor?.resolve( unselected ), AppColorsDark.primaryBackground );
    } );

    test( 'should highlight the selected navigation bar item', () {
      // Arrange
      final navigationBarTheme = theme.navigationBarTheme;

      // Act
      final selectedLabel = navigationBarTheme.labelTextStyle?.resolve( selected );
      final unselectedLabel = navigationBarTheme.labelTextStyle?.resolve( unselected );
      final selectedIcon = navigationBarTheme.iconTheme?.resolve( selected );
      final unselectedIcon = navigationBarTheme.iconTheme?.resolve( unselected );

      // Assert
      expect( selectedLabel?.color, AppColorsDark.primaryGreen );
      expect( selectedLabel?.fontWeight, FontWeight.w600 );
      expect( unselectedLabel?.color, AppColorsDark.tertiaryText );
      expect( unselectedLabel?.fontWeight, FontWeight.w500 );
      expect( selectedIcon?.color, AppColorsDark.primaryGreen );
      expect( unselectedIcon?.color, AppColorsDark.tertiaryText );
    } );
  } );

  group( 'Themes.lightTheme', () {
    final theme = Themes.lightTheme;

    test( 'should be a light Material 3 theme with the light semantic colors', () {
      // Assert
      expect( theme.brightness, Brightness.light );
      expect( theme.useMaterial3, isTrue );
      expect( theme.colorScheme.primary, AppColorsLight.primaryGreen );
      expect( theme.extension<AppSemanticColors>(), AppSemanticColors.light );
    } );

    test( 'should resolve the switch colors by selection', () {
      // Arrange
      final switchTheme = theme.switchTheme;

      // Assert
      expect( switchTheme.thumbColor?.resolve( selected ), isNotNull );
      expect( switchTheme.thumbColor?.resolve( unselected ), isNot( switchTheme.thumbColor?.resolve( selected ) ) );
      expect( switchTheme.trackColor?.resolve( selected ), isNotNull );
      expect( switchTheme.trackColor?.resolve( unselected ), isNot( switchTheme.trackColor?.resolve( selected ) ) );
    } );

    test( 'should resolve the checkbox colors by selection', () {
      // Arrange
      final checkboxTheme = theme.checkboxTheme;

      // Assert
      expect( checkboxTheme.fillColor?.resolve( selected ), isNotNull );
      expect( checkboxTheme.fillColor?.resolve( unselected ), isNot( checkboxTheme.fillColor?.resolve( selected ) ) );
      expect( checkboxTheme.checkColor?.resolve( unselected ), isNotNull );
    } );

    test( 'should highlight the selected navigation bar item', () {
      // Arrange
      final navigationBarTheme = theme.navigationBarTheme;

      // Act
      final selectedLabel = navigationBarTheme.labelTextStyle?.resolve( selected );
      final unselectedLabel = navigationBarTheme.labelTextStyle?.resolve( unselected );
      final selectedIcon = navigationBarTheme.iconTheme?.resolve( selected );
      final unselectedIcon = navigationBarTheme.iconTheme?.resolve( unselected );

      // Assert
      expect( selectedLabel?.color, AppColorsLight.primaryGreen );
      expect( selectedLabel?.fontWeight, FontWeight.w600 );
      expect( unselectedLabel?.color, AppColorsLight.tertiaryText );
      expect( unselectedLabel?.fontWeight, FontWeight.w500 );
      expect( selectedIcon?.color, AppColorsLight.primaryGreen );
      expect( unselectedIcon?.color, AppColorsLight.tertiaryText );
    } );
  } );
}
