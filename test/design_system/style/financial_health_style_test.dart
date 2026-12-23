import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/design_system/style/financial_health_style.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const fallback = Color( 0xFF123456 );

  /// Runs [read] with a context whose theme has the [colors] extension.
  Future<T> withContext<T>( WidgetTester tester, AppSemanticColors colors, T Function( BuildContext context ) read ) async {
    late T value;
    await tester.pumpWidget( Theme(
      data: ThemeData( extensions: [colors] ),
      child: Builder(
        builder: ( context ) {
          value = read( context );
          return const SizedBox.shrink();
        },
      ),
    ) );
    return value;
  }

  group( 'FinancialHealthStyle.levelColor', () {
    testWidgets( 'should map each level to its semantic color', ( tester ) async {
      // Arrange
      const colors = AppSemanticColors.dark;

      // Act
      final result = await withContext( tester, colors, ( context ) => {
        for ( final level in FinancialHealthLevelEnum.values )
          level: FinancialHealthStyle.levelColor( context, level, fallback: fallback ),
      } );

      // Assert
      expect( result, {
        FinancialHealthLevelEnum.veryGood: colors.healthGood,
        FinancialHealthLevelEnum.good: colors.healthGood,
        FinancialHealthLevelEnum.average: colors.healthAverage,
        FinancialHealthLevelEnum.bad: colors.healthBad,
      } );
    } );

    testWidgets( 'should use the fallback when there is no level (no score yet)', ( tester ) async {
      // Act
      final result = await withContext( tester, AppSemanticColors.light, ( context ) => FinancialHealthStyle.levelColor( context, null, fallback: fallback ) );

      // Assert
      expect( result, fallback );
    } );
  } );

  group( 'FinancialHealthStyle.pillarColor', () {
    testWidgets( 'should map each pillar to its semantic color in the light theme', ( tester ) async {
      // Arrange
      const colors = AppSemanticColors.light;

      // Act
      final result = await withContext( tester, colors, ( context ) => [
        for ( final pillar in FinancialHealthPillarEnum.values ) FinancialHealthStyle.pillarColor( context, pillar ),
      ] );

      // Assert
      expect( result, [colors.pillarSecurity, colors.pillarControl, colors.pillarCredit, colors.pillarWealth, colors.pillarPlanning] );
    } );

    testWidgets( 'should give every pillar a different color in both themes', ( tester ) async {
      for ( final colors in [AppSemanticColors.light, AppSemanticColors.dark] ) {
        // Act
        final result = await withContext( tester, colors, ( context ) => {
          for ( final pillar in FinancialHealthPillarEnum.values ) FinancialHealthStyle.pillarColor( context, pillar ),
        } );

        // Assert
        expect( result, hasLength( FinancialHealthPillarEnum.values.length ) );
      }
    } );
  } );

  group( 'FinancialHealthStyle.pillarIcon', () {
    test( 'should map each pillar to its icon', () {
      // Act
      final icons = [for ( final pillar in FinancialHealthPillarEnum.values ) FinancialHealthStyle.pillarIcon( pillar )];

      // Assert
      expect( icons, [
        Icons.shield_rounded,
        Icons.account_balance_wallet_rounded,
        Icons.credit_card_rounded,
        Icons.trending_up_rounded,
        Icons.track_changes_rounded,
      ] );
    } );
  } );
}
