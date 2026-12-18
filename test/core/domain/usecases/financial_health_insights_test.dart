import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_insights.dart';

void main() {
  IndicatorResultEntity result(
    FinancialHealthIndicatorEnum indicator, {
    IndicatorStatusEnum status = IndicatorStatusEnum.calculated,
    int? score,
    int? value,
  }) {
    return IndicatorResultEntity(indicator: indicator, status: status, weight: 10, score: score, value: value);
  }

  FinancialHealthInput input({ bool hasGoalWithoutDeadline = false }) {
    return FinancialHealthInput(completedMonths: const [], reserveMonths: 6, hasGoalWithoutDeadline: hasGoalWithoutDeadline);
  }

  /// Diversification calculated with 3 classes: no investment recommendation by itself.
  IndicatorResultEntity diversified() => result(FinancialHealthIndicatorEnum.diversification, score: 6000, value: 300);

  group( 'FinancialHealthInsights.strengths', () {
    test( 'should list the calculated indicators from 80 points on, best first, at most 3', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.savingsRate, score: 8000),
        result(FinancialHealthIndicatorEnum.expenseRatio, score: 7999),
        result(FinancialHealthIndicatorEnum.emergencyReserve, score: 10000),
        result(FinancialHealthIndicatorEnum.reserveCoverage, score: 9000),
        result(FinancialHealthIndicatorEnum.diversification, score: 8500),
      ];

      // Act
      final strengths = FinancialHealthInsights.strengths(indicators);

      // Assert
      expect(strengths, [
        FinancialHealthIndicatorEnum.emergencyReserve,
        FinancialHealthIndicatorEnum.reserveCoverage,
        FinancialHealthIndicatorEnum.diversification,
      ]);
    } );

    test( 'should include the indicator exactly at 80 points', () {
      // Act / Assert
      expect(FinancialHealthInsights.strengths([result(FinancialHealthIndicatorEnum.savingsRate, score: 8000)]), [FinancialHealthIndicatorEnum.savingsRate]);
    } );

    test( 'should ignore indicators that were not calculated', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.savingsRate, status: IndicatorStatusEnum.error, score: 10000),
        result(FinancialHealthIndicatorEnum.diversification, status: IndicatorStatusEnum.notApplicable),
        result(FinancialHealthIndicatorEnum.debtRatio, status: IndicatorStatusEnum.insufficientData),
      ];

      // Act / Assert
      expect(FinancialHealthInsights.strengths(indicators), isEmpty);
    } );
  } );

  group( 'FinancialHealthInsights.improvements', () {
    test( 'should list the calculated indicators below 60 points, worst first, at most 3', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.savingsRate, score: 6000),
        result(FinancialHealthIndicatorEnum.expenseRatio, score: 5999),
        result(FinancialHealthIndicatorEnum.emergencyReserve, score: 0),
        result(FinancialHealthIndicatorEnum.reserveCoverage, score: 3000),
        result(FinancialHealthIndicatorEnum.creditUtilization, score: 5000),
      ];

      // Act
      final improvements = FinancialHealthInsights.improvements(indicators);

      // Assert
      expect(improvements, [
        FinancialHealthIndicatorEnum.emergencyReserve,
        FinancialHealthIndicatorEnum.reserveCoverage,
        FinancialHealthIndicatorEnum.creditUtilization,
      ]);
    } );

    test( 'should never list an indicator without data as a point to improve', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.debtRatio, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.creditUtilization, status: IndicatorStatusEnum.notApplicable),
        result(FinancialHealthIndicatorEnum.highCostDebt, status: IndicatorStatusEnum.error, score: 0),
      ];

      // Act / Assert
      expect(FinancialHealthInsights.improvements(indicators), isEmpty);
    } );
  } );

  group( 'FinancialHealthInsights.recommendations', () {
    test( 'should recommend nothing when every indicator is fine', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.reserveCoverage, score: 10000, value: 600),
        result(FinancialHealthIndicatorEnum.expenseRatio, score: 5500, value: 8000),
        result(FinancialHealthIndicatorEnum.savingsRate, score: 1000, value: 0),
        result(FinancialHealthIndicatorEnum.creditUtilization, score: 2500, value: 7000),
        result(FinancialHealthIndicatorEnum.highCostDebt, score: 10000, value: 0),
        result(FinancialHealthIndicatorEnum.investmentRate, score: 2500, value: 100),
        result(FinancialHealthIndicatorEnum.longTermPlanning, score: 10000, value: 10000),
        diversified(),
      ];

      // Act / Assert
      expect(FinancialHealthInsights.recommendations(indicators, input()), isEmpty);
    } );

    test( 'should recommend building the reserve below 3 months of coverage', () {
      // Act
      final below = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.reserveCoverage, score: 5900, value: 299), diversified()], input());
      final exact = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.reserveCoverage, score: 6000, value: 300), diversified()], input());

      // Assert
      expect(below, [FinancialHealthInsights.buildReserve]);
      expect(exact, isEmpty);
    } );

    test( 'should recommend reviewing the expenses above 80% of the revenue or without revenue', () {
      // Act
      final above = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.expenseRatio, score: 3000, value: 8001), diversified()], input());
      final noRevenue = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.expenseRatio, score: 0), diversified()], input());

      // Assert
      expect(above, [FinancialHealthInsights.reviewExpenses]);
      expect(noRevenue, [FinancialHealthInsights.reviewExpenses]);
    } );

    test( 'should warn about expenses over the revenue with a negative savings rate or without revenue', () {
      // Act
      final negative = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.savingsRate, score: 0, value: -1), diversified()], input());
      final noRevenue = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.savingsRate, score: 0), diversified()], input());

      // Assert
      expect(negative, [FinancialHealthInsights.expensesOverRevenue]);
      expect(noRevenue, [FinancialHealthInsights.expensesOverRevenue]);
    } );

    test( 'should recommend reducing the card balance above 70% of the limit', () {
      // Act
      final above = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.creditUtilization, score: 1500, value: 7001), diversified()], input());

      // Assert
      expect(above, [FinancialHealthInsights.reduceCardBalance]);
    } );

    test( 'should recommend paying the high cost debts when there are any', () {
      // Act
      final some = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.highCostDebt, score: 9000, value: 1), diversified()], input());

      // Assert
      expect(some, [FinancialHealthInsights.payHighCostDebt]);
    } );

    test( 'should recommend the first contributions without investments or without net contributions', () {
      // Act
      final noInvestments = FinancialHealthInsights.recommendations([
        result(FinancialHealthIndicatorEnum.diversification, status: IndicatorStatusEnum.notApplicable),
      ], input());
      final noContributions = FinancialHealthInsights.recommendations([
        result(FinancialHealthIndicatorEnum.investmentRate, score: 0, value: 0),
        diversified(),
      ], input());

      // Assert
      expect(noInvestments, [FinancialHealthInsights.firstContributions]);
      expect(noContributions, [FinancialHealthInsights.firstContributions]);
    } );

    test( 'should recommend reviewing the distribution with a single asset class', () {
      // Act
      final single = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.diversification, score: 2000, value: 100)], input());
      final two = FinancialHealthInsights.recommendations([result(FinancialHealthIndicatorEnum.diversification, score: 4000, value: 200)], input());

      // Assert
      expect(single, [FinancialHealthInsights.reviewDistribution]);
      expect(two, isEmpty);
    } );

    test( 'should recommend setting deadlines when some goal has none', () {
      // Arrange
      final indicators = [result(FinancialHealthIndicatorEnum.longTermPlanning, score: 5000, value: 5000), diversified()];

      // Act / Assert
      expect(FinancialHealthInsights.recommendations(indicators, input(hasGoalWithoutDeadline: true)), [FinancialHealthInsights.setGoalDeadlines]);
      expect(FinancialHealthInsights.recommendations(indicators, input()), isEmpty);
    } );

    test( 'should not recommend anything based on indicators without data', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.reserveCoverage, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.expenseRatio, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.savingsRate, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.creditUtilization, status: IndicatorStatusEnum.notApplicable),
        result(FinancialHealthIndicatorEnum.highCostDebt, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.investmentRate, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.longTermPlanning, status: IndicatorStatusEnum.error),
        result(FinancialHealthIndicatorEnum.diversification, status: IndicatorStatusEnum.error),
      ];

      // Act / Assert
      expect(FinancialHealthInsights.recommendations(indicators, input(hasGoalWithoutDeadline: true)), isEmpty);
    } );

    test( 'should not recommend contributions when the diversification indicator is missing', () {
      // Act / Assert
      expect(FinancialHealthInsights.recommendations(const [], input()), isEmpty);
    } );

    test( 'should order the recommendations by the score of the related indicator, lowest first', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.reserveCoverage, score: 4000, value: 200),
        result(FinancialHealthIndicatorEnum.expenseRatio, score: 1000, value: 9500),
        result(FinancialHealthIndicatorEnum.creditUtilization, score: 2500, value: 7500),
        result(FinancialHealthIndicatorEnum.highCostDebt, score: 7500, value: 800),
        result(FinancialHealthIndicatorEnum.longTermPlanning, score: 5000, value: 5000),
        result(FinancialHealthIndicatorEnum.diversification, score: 2000, value: 100),
        result(FinancialHealthIndicatorEnum.investmentRate, score: 0, value: 0),
      ];

      // Act
      final recommendations = FinancialHealthInsights.recommendations(indicators, input(hasGoalWithoutDeadline: true));

      // Assert
      expect(recommendations, [
        FinancialHealthInsights.firstContributions,
        FinancialHealthInsights.reviewExpenses,
        FinancialHealthInsights.reviewDistribution,
        FinancialHealthInsights.reduceCardBalance,
        FinancialHealthInsights.buildReserve,
        FinancialHealthInsights.setGoalDeadlines,
        FinancialHealthInsights.payHighCostDebt,
      ]);
    } );

    test( 'should expose stable i18n keys', () {
      // Assert
      expect(FinancialHealthInsights.buildReserve, "build_reserve");
      expect(FinancialHealthInsights.reviewExpenses, "review_expenses");
      expect(FinancialHealthInsights.expensesOverRevenue, "expenses_over_revenue");
      expect(FinancialHealthInsights.reduceCardBalance, "reduce_card_balance");
      expect(FinancialHealthInsights.payHighCostDebt, "pay_high_cost_debt");
      expect(FinancialHealthInsights.firstContributions, "first_contributions");
      expect(FinancialHealthInsights.reviewDistribution, "review_distribution");
      expect(FinancialHealthInsights.setGoalDeadlines, "set_goal_deadlines");
    } );
  } );
}
