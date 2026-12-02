import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_dark.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_light.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';

void main() {
  const red = Color( 0xFFFF0000 );
  const blue = Color( 0xFF0000FF );

  group( 'AppSemanticColors presets', () {
    test( 'should map the dark and light palettes', () {
      // Assert
      expect( AppSemanticColors.dark.revenue, AppColorsDark.primaryGreen );
      expect( AppSemanticColors.dark.essentialExpense, AppColorsDark.primaryBlue );
      expect( AppSemanticColors.dark.nonEssentialExpense, AppColorsDark.neonPurple );
      expect( AppSemanticColors.dark.subtleBorder, AppColorsDark.elevatedCardBackground );
      expect( AppSemanticColors.dark.expense, AppColorsDark.expenses );
      expect( AppSemanticColors.dark.transfer, AppColorsDark.primaryBlue );
      expect( AppSemanticColors.dark.investment, AppColorsDark.investment );
      expect( AppSemanticColors.light.revenue, AppColorsLight.primaryGreen );
      expect( AppSemanticColors.light.essentialExpense, AppColorsLight.primaryBlue );
      expect( AppSemanticColors.light.nonEssentialExpense, AppColorsLight.primaryPurple );
      expect( AppSemanticColors.light.subtleBorder, AppColorsLight.neonBlue );
      expect( AppSemanticColors.light.expense, AppColorsLight.expenses );
      expect( AppSemanticColors.light.transfer, AppColorsLight.darkBlue );
      expect( AppSemanticColors.light.investment, AppColorsLight.investment );
    } );
  } );

  group( 'AppSemanticColors.of', () {
    Future<AppSemanticColors> resolve( WidgetTester tester, ThemeData theme ) async {
      late AppSemanticColors colors;
      await tester.pumpWidget( Theme(
        data: theme,
        child: Builder(
          builder: ( context ) {
            colors = AppSemanticColors.of( context );
            return const SizedBox.shrink();
          },
        ),
      ) );
      return colors;
    }

    testWidgets( 'should read the extension registered in the theme', ( tester ) async {
      // Arrange
      final custom = AppSemanticColors.light.copyWith( revenue: red );

      // Act
      final colors = await resolve( tester, ThemeData( extensions: [custom] ) );

      // Assert
      expect( colors, same( custom ) );
    } );

    testWidgets( 'should fall back to the dark preset on a dark theme without the extension', ( tester ) async {
      // Act
      final colors = await resolve( tester, ThemeData( brightness: Brightness.dark ) );

      // Assert
      expect( colors, same( AppSemanticColors.dark ) );
    } );

    testWidgets( 'should fall back to the light preset on a light theme without the extension', ( tester ) async {
      // Act
      final colors = await resolve( tester, ThemeData( brightness: Brightness.light ) );

      // Assert
      expect( colors, same( AppSemanticColors.light ) );
    } );
  } );

  group( 'AppSemanticColors.copyWith', () {
    test( 'should replace only the informed colors', () {
      // Act
      final copy = AppSemanticColors.dark.copyWith( essentialExpense: red, subtleBorder: blue );

      // Assert
      expect( copy.revenue, AppSemanticColors.dark.revenue );
      expect( copy.essentialExpense, red );
      expect( copy.nonEssentialExpense, AppSemanticColors.dark.nonEssentialExpense );
      expect( copy.subtleBorder, blue );
      expect( copy.expense, AppSemanticColors.dark.expense );
      expect( copy.transfer, AppSemanticColors.dark.transfer );
      expect( copy.investment, AppSemanticColors.dark.investment );
    } );

    test( 'should keep every color when nothing is informed', () {
      // Act
      final copy = AppSemanticColors.light.copyWith();

      // Assert
      expect( copy.revenue, AppSemanticColors.light.revenue );
      expect( copy.essentialExpense, AppSemanticColors.light.essentialExpense );
      expect( copy.nonEssentialExpense, AppSemanticColors.light.nonEssentialExpense );
      expect( copy.subtleBorder, AppSemanticColors.light.subtleBorder );
      expect( copy.expense, AppSemanticColors.light.expense );
      expect( copy.transfer, AppSemanticColors.light.transfer );
      expect( copy.investment, AppSemanticColors.light.investment );
    } );

    test( 'should replace every color when all are informed', () {
      // Act
      final copy = AppSemanticColors.light.copyWith( revenue: red, essentialExpense: red, nonEssentialExpense: red, subtleBorder: red, expense: red, transfer: red, investment: red );

      // Assert
      expect( [copy.revenue, copy.essentialExpense, copy.nonEssentialExpense, copy.subtleBorder, copy.expense, copy.transfer, copy.investment], everyElement( red ) );
    } );
  } );

  group( 'AppSemanticColors.lerp', () {
    const from = AppSemanticColors( revenue: red, essentialExpense: red, nonEssentialExpense: red, subtleBorder: red, expense: red, transfer: red, investment: red );
    const to = AppSemanticColors( revenue: blue, essentialExpense: blue, nonEssentialExpense: blue, subtleBorder: blue, expense: blue, transfer: blue, investment: blue );

    test( 'should return itself when the other extension is not AppSemanticColors', () {
      // Act / Assert
      expect( from.lerp( null, 0.5 ), same( from ) );
    } );

    test( 'should interpolate every color', () {
      // Act
      final start = from.lerp( to, 0 );
      final middle = from.lerp( to, 0.5 );
      final end = from.lerp( to, 1 );

      // Assert
      expect( start.revenue, red );
      expect( end.subtleBorder, blue );
      expect( middle.essentialExpense, Color.lerp( red, blue, 0.5 ) );
      expect( middle.nonEssentialExpense, Color.lerp( red, blue, 0.5 ) );
      expect( middle.expense, Color.lerp( red, blue, 0.5 ) );
      expect( middle.transfer, Color.lerp( red, blue, 0.5 ) );
      expect( middle.investment, Color.lerp( red, blue, 0.5 ) );
    } );
  } );
}
