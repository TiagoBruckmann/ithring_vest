import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_formatter.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  /// Pumps the app shell (flutter_i18n loaded) and returns a context below it.
  Future<BuildContext> pumpContext( WidgetTester tester ) async {
    late BuildContext captured;
    await pumpApp(tester, Builder(builder: ( context ) {
      captured = context;
      return const SizedBox.shrink();
    }));
    return captured;
  }

  group( 'HealthFormatter.points', () {
    test( 'should round the x100 score to whole points (half up)', () {
      expect(HealthFormatter.points(0), 0);
      expect(HealthFormatter.points(8549), 85);
      expect(HealthFormatter.points(8550), 86);
      expect(HealthFormatter.points(10000), 100);
    } );
  } );

  group( 'HealthFormatter.indicatorValue', () {
    testWidgets( 'should return null when the indicator has no value', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(value: null));

      // Assert
      expect(value, isNull);
    } );

    testWidgets( 'should return null when the indicator was not calculated', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(status: IndicatorStatusEnum.error, score: null, value: 500));

      // Assert
      expect(value, isNull);
    } );

    testWidgets( 'should show the reserve coverage in months with one decimal', ( tester ) async {
      // Arrange
      Session.user = buildUser();
      final context = await pumpContext(tester);

      // Act
      final withDecimal = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.reserveCoverage, value: 259));
      final whole = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.reserveCoverage, value: 300));

      // Assert
      expect(withDecimal, "2,5 meses");
      expect(whole, "3 meses");
    } );

    testWidgets( 'should use the decimal separator of the user currency', ( tester ) async {
      // Arrange
      final user = buildUser();
      Session.user = UserEntity(
        id: user.id,
        photoUrl: user.photoUrl,
        name: user.name,
        email: user.email,
        coinAcronym: "USD",
        coinSymbol: "\$",
        thousandSeparator: ",",
        decimalSeparator: ".",
        stepMissing: user.stepMissing,
        financialBalance: user.financialBalance,
        settings: user.settings,
        oldBalance: 0,
        isRegisterFinished: true,
        decimalPlaces: 2,
        createdAt: user.createdAt,
      );
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.reserveCoverage, value: 150));

      // Assert
      expect(value, "1.5 meses");
    } );

    testWidgets( 'should fall back to the comma without a user separator', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.reserveCoverage, value: 120));

      // Assert
      expect(value, "1,2 meses");
    } );

    testWidgets( 'should show the number of asset classes of the diversification', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.diversification, value: 300));

      // Assert
      expect(value, "3 classes");
    } );

    testWidgets( 'should return null for the planning criteria', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.longTermPlanning, value: 6000));

      // Assert
      expect(value, isNull);
    } );

    testWidgets( 'should show the other indicators as a whole percentage', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act
      final value = HealthFormatter.indicatorValue(context, buildIndicator(indicator: FinancialHealthIndicatorEnum.expenseRatio, value: 7500));

      // Assert
      expect(value, "75%");
    } );
  } );

  group( 'HealthFormatter.shortMonthName', () {
    testWidgets( 'should abbreviate the month name to three letters', ( tester ) async {
      // Arrange
      final context = await pumpContext(tester);

      // Act / Assert
      expect(HealthFormatter.shortMonthName(context, "2026-05"), "Mai");
      expect(HealthFormatter.shortMonthName(context, "2026-12"), "Dez");
    } );
  } );
}
