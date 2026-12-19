import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';

void main() {
  group( 'FinancialHealthIndicatorEnum', () {
    test( 'should have the 14 indicators of the engine', () {
      // Act / Assert
      expect(FinancialHealthIndicatorEnum.values, hasLength(14));
      expect(FinancialHealthIndicatorEnum.values.map((indicator) => indicator.key).toSet(), hasLength(14));
    } );

    test( 'should group the indicators by pillar like the guide', () {
      // Act
      List<FinancialHealthIndicatorEnum> of( FinancialHealthPillarEnum pillar ) {
        return FinancialHealthIndicatorEnum.values.where((indicator) => indicator.pillar == pillar).toList();
      }

      // Assert
      expect(of(FinancialHealthPillarEnum.security), [
        FinancialHealthIndicatorEnum.emergencyReserve, FinancialHealthIndicatorEnum.reserveCoverage, FinancialHealthIndicatorEnum.incomeStability,
      ]);
      expect(of(FinancialHealthPillarEnum.control), [
        FinancialHealthIndicatorEnum.expenseRatio, FinancialHealthIndicatorEnum.budgetCompliance, FinancialHealthIndicatorEnum.savingsRate,
      ]);
      expect(of(FinancialHealthPillarEnum.credit), [
        FinancialHealthIndicatorEnum.debtRatio, FinancialHealthIndicatorEnum.creditUtilization, FinancialHealthIndicatorEnum.highCostDebt,
      ]);
      expect(of(FinancialHealthPillarEnum.wealth), [
        FinancialHealthIndicatorEnum.netWorthEvolution, FinancialHealthIndicatorEnum.investmentRate, FinancialHealthIndicatorEnum.diversification,
      ]);
      expect(of(FinancialHealthPillarEnum.planning), [
        FinancialHealthIndicatorEnum.goalProgress, FinancialHealthIndicatorEnum.longTermPlanning,
      ]);
    } );

    test( 'should read every indicator back from its key', () {
      for ( final indicator in FinancialHealthIndicatorEnum.values ) {
        // Act / Assert
        expect(FinancialHealthIndicatorEnum.fromKey(indicator.key), indicator);
      }

      expect(FinancialHealthIndicatorEnum.fromKey("emergency_reserve"), FinancialHealthIndicatorEnum.emergencyReserve);
    } );

    test( 'should throw FormatException when the key is unknown', () {
      // Act / Assert
      expect(() => FinancialHealthIndicatorEnum.fromKey("emergencyReserve"), throwsFormatException);
      expect(() => FinancialHealthIndicatorEnum.fromKey(""), throwsFormatException);
    } );
  } );
}
