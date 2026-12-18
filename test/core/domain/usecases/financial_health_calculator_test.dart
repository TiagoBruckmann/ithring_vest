import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_insights.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';

/// Money in BRL minor units (value x 100); scores and percentages in the x100 scale
/// (10000 = 100 points / 100%).
void main() {
  final evaluatedAt = DateTime.utc(2026, 11, 19, 12);

  MonthlySummaryEntity month(
    String monthKey, {
    int revenue = 0,
    int essential = 0,
    int nonEssential = 0,
    int investments = 0,
    int categoriesCount = 5,
    int withLimit = 0,
    int withinLimit = 0,
    bool hasReleases = false,
    bool isPartial = false,
  }) {
    return MonthlySummaryEntity(
      monthKey: monthKey,
      revenue: revenue,
      essentialSpent: essential,
      nonEssentialSpent: nonEssential,
      investments: investments,
      coinAcronym: "BRL",
      isPartial: isPartial,
      categoriesCount: categoriesCount,
      categoriesWithLimit: withLimit,
      categoriesWithinLimit: withinLimit,
      hasReleases: hasReleases,
    );
  }

  /// Three complete months with data whose totals are concentrated in the last one (the
  /// indicators use the ratio of the sums, so this is the same as spreading them).
  List<MonthlySummaryEntity> recent({
    int revenue = 0,
    int essential = 0,
    int nonEssential = 0,
    int investments = 0,
    int withLimit = 0,
    int withinLimit = 0,
    bool isPartial = false,
  }) {
    return [
      month("2026-08"),
      month("2026-09"),
      month(
        "2026-10",
        revenue: revenue,
        essential: essential,
        nonEssential: nonEssential,
        investments: investments,
        withLimit: withLimit,
        withinLimit: withinLimit,
        isPartial: isPartial,
      ),
    ];
  }

  FinancialHealthInput input({
    List<MonthlySummaryEntity> months = const [],
    int currentEssentialSpent = 0,
    int? reserveAmount = 0,
    int reserveMonths = 6,
    int? cardsSpent,
    int? cardsLimit,
    bool isCreditPartial = false,
    int? monthlyDebtInstallments,
    int? highCostDebtBalance,
    int? totalDebtBalance,
    Set<AssetClassEnum> assetClasses = const {},
    int netWorth = 0,
    bool isNetWorthPartial = false,
    int? previousNetWorth,
    List<GoalProgressInput> goals = const [],
    int goalsCount = 0,
    bool isGoalPartial = false,
    bool hasGoalWithDeadline = false,
    bool hasGoalWithoutDeadline = false,
    bool hasContributionGoal = false,
  }) {
    return FinancialHealthInput(
      completedMonths: months,
      currentEssentialSpent: currentEssentialSpent,
      reserveAmount: reserveAmount,
      reserveMonths: reserveMonths,
      cardsSpent: cardsSpent,
      cardsLimit: cardsLimit,
      isCreditPartial: isCreditPartial,
      monthlyDebtInstallments: monthlyDebtInstallments,
      highCostDebtBalance: highCostDebtBalance,
      totalDebtBalance: totalDebtBalance,
      assetClasses: assetClasses,
      netWorth: netWorth,
      isNetWorthPartial: isNetWorthPartial,
      previousNetWorth: previousNetWorth,
      goals: goals,
      goalsCount: goalsCount,
      isGoalPartial: isGoalPartial,
      hasGoalWithDeadline: hasGoalWithDeadline,
      hasGoalWithoutDeadline: hasGoalWithoutDeadline,
      hasContributionGoal: hasContributionGoal,
    );
  }

  void expectInsufficient( IndicatorResultEntity result ) {
    expect(result.status, IndicatorStatusEnum.insufficientData);
    expect(result.score, isNull);
    expect(result.value, isNull);
  }

  void expectNotApplicable( IndicatorResultEntity result ) {
    expect(result.status, IndicatorStatusEnum.notApplicable);
    expect(result.score, isNull);
  }

  /// Every indicator of a user with an excellent and complete situation scores 100.
  FinancialHealthInput perfectInput() {
    return input(
      months: [
        for ( var index = 5; index <= 10; index++ )
          month(
            "2026-${index.toString().padLeft(2, "0")}",
            revenue: 1000000,
            essential: 200000,
            nonEssential: 100000,
            investments: 200000,
            withLimit: 4,
            withinLimit: 4,
            hasReleases: true,
          ),
      ],
      reserveAmount: 1200000,
      cardsSpent: 0,
      cardsLimit: 100000,
      monthlyDebtInstallments: 0,
      highCostDebtBalance: 0,
      totalDebtBalance: 0,
      assetClasses: {AssetClassEnum.fixedIncome, AssetClassEnum.stocks, AssetClassEnum.realEstateFunds, AssetClassEnum.etfs, AssetClassEnum.crypto},
      netWorth: 1200000,
      previousNetWorth: 1000000,
      goals: [( accumulated: 500000, target: 500000, weight: 3 )],
      goalsCount: 1,
      hasGoalWithDeadline: true,
      hasContributionGoal: true,
    );
  }

  // ------------------------------------------------------------------ security

  group( 'FinancialHealthCalculator.emergencyReserve', () {
    test( 'should be insufficient data when the reserve is in a currency without quotation', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.emergencyReserve(input(reserveAmount: null, currentEssentialSpent: 1000)));
    } );

    test( 'should be insufficient data without essential expenses', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.emergencyReserve(input(reserveAmount: 1000)));
    } );

    test( 'should be insufficient data when the reserve months setting is zero', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.emergencyReserve(input(reserveAmount: 1000, currentEssentialSpent: 1000, reserveMonths: 0)));
    } );

    test( 'should score 0 without a reserve (minimum)', () {
      // Act
      final result = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 0);
      expect(result.value, 0);
      expect(result.weight, 40);
    } );

    test( 'should score the progress towards reserve months x essential expenses (intermediate)', () {
      // Arrange: target = 6 x 1.000,00 = 6.000,00; reserve = 3.000,00 -> 50%.
      final result = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000, reserveAmount: 300000));

      // Assert
      expect(result.score, 5000);
      expect(result.value, 5000);
    } );

    test( 'should use the reserve months setting of the user', () {
      // Arrange: target = 3 x 1.000,00; reserve = 3.000,00 -> 100%.
      final result = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000, reserveAmount: 300000, reserveMonths: 3));

      // Assert
      expect(result.score, 10000);
    } );

    test( 'should score 100 when the reserve reaches the target and cap it above (maximum)', () {
      // Act
      final exact = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000, reserveAmount: 600000));
      final above = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000, reserveAmount: 6000000));

      // Assert
      expect(exact.score, 10000);
      expect(above.score, 10000);
      expect(above.value, 10000);
    } );

    test( 'should treat a negative reserve as zero', () {
      // Act
      final result = FinancialHealthCalculator.emergencyReserve(input(currentEssentialSpent: 100000, reserveAmount: -50000));

      // Assert
      expect(result.score, 0);
    } );
  } );

  group( 'FinancialHealthCalculator.monthlyEssentialExpenses', () {
    test( 'should use the current month when there is no complete month', () {
      // Act / Assert
      expect(FinancialHealthCalculator.monthlyEssentialExpenses(input(currentEssentialSpent: 12345)), 12345);
    } );

    test( 'should average only the last 3 complete months with data', () {
      // Arrange
      final months = [
        month("2026-06", essential: 9000000),
        month("2026-07", essential: 100000),
        month("2026-08", essential: 200000),
        month("2026-09", essential: 999999, categoriesCount: 0),
        month("2026-10", essential: 600000),
      ];

      // Act
      final result = FinancialHealthCalculator.monthlyEssentialExpenses(input(months: months, currentEssentialSpent: 1));

      // Assert: (200.000 + 600.000) / 2; July and June are older than the last 3 months.
      expect(result, 400000);
    } );

    test( 'should fall back to the current month when the recent months have no data', () {
      // Arrange
      final months = [
        month("2026-08", essential: 100, categoriesCount: 0),
        month("2026-09", essential: 100, categoriesCount: 0),
      ];

      // Act / Assert
      expect(FinancialHealthCalculator.monthlyEssentialExpenses(input(months: months, currentEssentialSpent: 777)), 777);
    } );

    test( 'should round the average half-even', () {
      // Act
      final upToEven = FinancialHealthCalculator.monthlyEssentialExpenses(input(months: [month("2026-09", essential: 1), month("2026-10", essential: 2)]));
      final downToEven = FinancialHealthCalculator.monthlyEssentialExpenses(input(months: [month("2026-09"), month("2026-10", essential: 1)]));

      // Assert: 1.5 -> 2 and 0.5 -> 0.
      expect(upToEven, 2);
      expect(downToEven, 0);
    } );
  } );

  group( 'FinancialHealthCalculator.reserveCoverage', () {
    test( 'should be insufficient data without reserve value or essential expenses', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.reserveCoverage(input(reserveAmount: null, currentEssentialSpent: 1000)));
      expectInsufficient(FinancialHealthCalculator.reserveCoverage(input(reserveAmount: 1000)));
    } );

    final table = <int, int>{0: 0, 1: 2000, 2: 4000, 3: 6000, 4: 7500, 5: 9000, 6: 10000, 7: 10000, 24: 10000};
    for ( final entry in table.entries ) {
      test( 'should score ${entry.value} for ${entry.key} months of coverage', () {
        // Act
        final result = FinancialHealthCalculator.reserveCoverage(input(currentEssentialSpent: 100000, reserveAmount: entry.key * 100000));

        // Assert
        expect(result.status, IndicatorStatusEnum.calculated);
        expect(result.score, entry.value);
        expect(result.value, entry.key * 100);
        expect(result.weight, 35);
      } );
    }

    test( 'should interpolate linearly between the months', () {
      // Act
      final twoAndHalf = FinancialHealthCalculator.reserveCoverage(input(currentEssentialSpent: 100000, reserveAmount: 250000));
      final fourAndHalf = FinancialHealthCalculator.reserveCoverage(input(currentEssentialSpent: 100000, reserveAmount: 450000));
      final halfMonth = FinancialHealthCalculator.reserveCoverage(input(currentEssentialSpent: 100000, reserveAmount: 50000));

      // Assert: 40 + (60 - 40) x 0.5; 75 + (90 - 75) x 0.5; 0 + 20 x 0.5.
      expect(twoAndHalf.score, 5000);
      expect(twoAndHalf.value, 250);
      expect(fourAndHalf.score, 8250);
      expect(halfMonth.score, 1000);
    } );

    test( 'should treat a negative reserve as zero months', () {
      // Act
      final result = FinancialHealthCalculator.reserveCoverage(input(currentEssentialSpent: 100000, reserveAmount: -1));

      // Assert
      expect(result.score, 0);
      expect(result.value, 0);
    } );
  } );

  group( 'FinancialHealthCalculator.coverageScore', () {
    test( 'should round the interpolation half-even', () {
      // Act / Assert: 1/3 month -> 20 x 1/3 = 6.666... points -> 667.
      expect(FinancialHealthCalculator.coverageScore(1, 3), 667);
      // 5 + 1/2 months -> 90 + 10 x 0.5 = 95.
      expect(FinancialHealthCalculator.coverageScore(11, 2), 9500);
    } );

    test( 'should not overflow with a huge reserve', () {
      // Act / Assert
      expect(FinancialHealthCalculator.coverageScore(99999999999999, 1), 10000);
    } );
  } );

  group( 'FinancialHealthCalculator.incomeStability', () {
    /// 6 months alternating `mean ± deviation`: the coefficient of variation is deviation / mean.
    List<MonthlySummaryEntity> alternating( int mean, int deviation ) {
      return [
        for ( var index = 0; index < 6; index++ )
          month("2026-0${index + 4}", revenue: index.isEven ? mean + deviation : mean - deviation),
      ];
    }

    test( 'should be insufficient data with less than 6 complete months', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.incomeStability(input(months: alternating(10000, 0).sublist(1))));
    } );

    test( 'should be insufficient data when one of the last 6 months has no data', () {
      // Arrange
      final months = [...alternating(10000, 0).sublist(1), month("2026-10", revenue: 10000, categoriesCount: 0)];

      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.incomeStability(input(months: months)));
    } );

    test( 'should ignore months older than the last 6', () {
      // Arrange
      final months = [month("2026-03", categoriesCount: 0), ...alternating(10000, 0)];

      // Act
      final result = FinancialHealthCalculator.incomeStability(input(months: months));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
    } );

    test( 'should be insufficient data without revenue', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.incomeStability(input(months: alternating(0, 0))));
    } );

    test( 'should score 100 with a constant revenue (maximum)', () {
      // Act
      final result = FinancialHealthCalculator.incomeStability(input(months: alternating(500000, 0)));

      // Assert
      expect(result.score, 10000);
      expect(result.value, 0);
      expect(result.weight, 25);
    } );

    final bands = <int, int>{
      500: 10000, 501: 9000, 1000: 9000, 1001: 8000, 1500: 8000, 2000: 7000, 2500: 5500, 3000: 5500, 3500: 3500,
      4000: 3500, 4500: 2000, 5000: 2000, 5001: 0, 9000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} for a coefficient of variation of ${entry.key / 100}%', () {
        // Act
        final result = FinancialHealthCalculator.incomeStability(input(months: alternating(10000, entry.key)));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
      } );
    }
  } );

  // ------------------------------------------------------------------ control

  group( 'FinancialHealthCalculator.expenseRatio', () {
    test( 'should be insufficient data with less than 3 complete months (no history)', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.expenseRatio(input()));
      expectInsufficient(FinancialHealthCalculator.expenseRatio(input(months: recent(revenue: 100, essential: 10).sublist(1))));
    } );

    test( 'should be insufficient data when one of the last 3 months has no data', () {
      // Arrange
      final months = [...recent(revenue: 100, essential: 10).sublist(0, 2), month("2026-10", revenue: 100, categoriesCount: 0)];

      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.expenseRatio(input(months: months)));
    } );

    test( 'should be insufficient data without revenue and without expenses', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.expenseRatio(input(months: recent())));
    } );

    test( 'should score 0 without revenue but with expenses', () {
      // Act
      final result = FinancialHealthCalculator.expenseRatio(input(months: recent(essential: 1, isPartial: true)));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 0);
      expect(result.value, isNull);
      expect(result.isPartial, isTrue);
    } );

    final bands = <int, int>{
      0: 10000, 5000: 10000, 5001: 9000, 6000: 9000, 6001: 7500, 7000: 7500, 8000: 5500, 9000: 3000, 10000: 1000, 10001: 0, 25000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} when the expenses are ${entry.key / 100}% of the revenue', () {
        // Act
        final result = FinancialHealthCalculator.expenseRatio(input(months: recent(revenue: 1000000, essential: entry.key * 100)));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.isPartial, isFalse);
      } );
    }

    test( 'should use the ratio of the sums, not the average of the monthly ratios', () {
      // Arrange: 150.000 / 300.000 = 50% (the average of the ratios would be 75%).
      final months = [
        month("2026-08", revenue: 200000, essential: 50000),
        month("2026-09", revenue: 50000, nonEssential: 50000),
        month("2026-10", revenue: 50000, essential: 50000),
      ];

      // Act
      final result = FinancialHealthCalculator.expenseRatio(input(months: months));

      // Assert
      expect(result.value, 5000);
      expect(result.score, 10000);
    } );

    test( 'should not count the investments as expenses', () {
      // Act
      final result = FinancialHealthCalculator.expenseRatio(input(months: recent(revenue: 1000000, essential: 300000, investments: 700000)));

      // Assert
      expect(result.value, 3000);
    } );

    test( 'should be partial when a month left out a currency without quotation', () {
      // Act
      final result = FinancialHealthCalculator.expenseRatio(input(months: recent(revenue: 1000000, essential: 300000, isPartial: true)));

      // Assert
      expect(result.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.budgetCompliance', () {
    test( 'should be insufficient data with less than 3 complete months', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.budgetCompliance(input(months: recent(withLimit: 1, withinLimit: 1).sublist(1))));
    } );

    test( 'should be insufficient data without categories with limit and expenses', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.budgetCompliance(input(months: recent())));
    } );

    final bands = <int, int>{
      100: 10000, 99: 9000, 90: 9000, 89: 8000, 80: 8000, 79: 6500, 70: 6500, 69: 5000, 60: 5000, 59: 3000, 40: 3000,
      39: 1500, 20: 1500, 19: 0, 0: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} when ${entry.key}% of the categories stayed within the limit', () {
        // Act
        final result = FinancialHealthCalculator.budgetCompliance(input(months: recent(withLimit: 100, withinLimit: entry.key)));

        // Assert
        expect(result.value, entry.key * 100);
        expect(result.score, entry.value);
        expect(result.weight, 35);
      } );
    }

    test( 'should sum the categories of the last 3 months only', () {
      // Arrange
      final months = [
        month("2026-07", withLimit: 10),
        month("2026-08", withLimit: 2, withinLimit: 2),
        month("2026-09", withLimit: 1),
        month("2026-10", withLimit: 1, withinLimit: 1),
      ];

      // Act
      final result = FinancialHealthCalculator.budgetCompliance(input(months: months));

      // Assert: 3 of 4.
      expect(result.value, 7500);
      expect(result.score, 6500);
    } );

    test( 'should cap the compliance at 100% when the counters are inconsistent', () {
      // Act
      final result = FinancialHealthCalculator.budgetCompliance(input(months: recent(withLimit: 2, withinLimit: 5)));

      // Assert
      expect(result.value, 10000);
      expect(result.score, 10000);
    } );
  } );

  group( 'FinancialHealthCalculator.savingsRate', () {
    test( 'should be insufficient data without history or without revenue and expenses', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.savingsRate(input()));
      expectInsufficient(FinancialHealthCalculator.savingsRate(input(months: recent())));
    } );

    test( 'should score 0 without revenue but with expenses', () {
      // Act
      final result = FinancialHealthCalculator.savingsRate(input(months: recent(nonEssential: 100)));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 0);
      expect(result.value, isNull);
    } );

    final bands = <int, int>{
      10000: 10000, 2000: 10000, 1999: 9000, 1500: 9000, 1499: 7500, 1000: 7500, 999: 5000, 500: 5000, 499: 2500,
      100: 2500, 99: 1000, 0: 1000, -1: 0, -5000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} for a savings rate of ${entry.key / 100}%', () {
        // Act
        final result = FinancialHealthCalculator.savingsRate(input(months: recent(revenue: 1000000, essential: 1000000 - entry.key * 100)));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.weight, 25);
      } );
    }

    test( 'should not count the investments as expenses and keep the partial flag', () {
      // Act
      final result = FinancialHealthCalculator.savingsRate(input(months: recent(revenue: 1000000, essential: 900000, investments: 500000, isPartial: true)));

      // Assert
      expect(result.value, 1000);
      expect(result.isPartial, isTrue);
    } );
  } );

  // ------------------------------------------------------------------ credit

  group( 'FinancialHealthCalculator.debtRatio', () {
    test( 'should be insufficient data without debts (liabilities are V2)', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.debtRatio(input(months: recent(revenue: 300000))));
    } );

    test( 'should be insufficient data without history or without revenue', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.debtRatio(input(monthlyDebtInstallments: 100)));
      expectInsufficient(FinancialHealthCalculator.debtRatio(input(months: recent(essential: 100), monthlyDebtInstallments: 100)));
    } );

    test( 'should be insufficient data when the monthly revenue rounds to zero', () {
      // Act / Assert: 1 / 3 months -> 0.
      expectInsufficient(FinancialHealthCalculator.debtRatio(input(months: recent(revenue: 1), monthlyDebtInstallments: 1)));
    } );

    // Monthly revenue = 300.000 / 3 = 100.000 -> ratio (basis points) = installments / 10.
    final bands = <int, int>{
      0: 10000, 1000: 10000, 1001: 9000, 2000: 9000, 3000: 7500, 4000: 5500, 5000: 3000, 6000: 1500, 6001: 0, 12000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} when the installments are ${entry.key / 100}% of the monthly revenue', () {
        // Act
        final result = FinancialHealthCalculator.debtRatio(input(months: recent(revenue: 300000), monthlyDebtInstallments: entry.key * 10));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.weight, 40);
      } );
    }

    test( 'should treat negative installments as zero', () {
      // Act
      final result = FinancialHealthCalculator.debtRatio(input(months: recent(revenue: 300000), monthlyDebtInstallments: -100));

      // Assert
      expect(result.value, 0);
      expect(result.score, 10000);
    } );
  } );

  group( 'FinancialHealthCalculator.creditUtilization', () {
    test( 'should be not applicable without an active card', () {
      // Act / Assert
      expectNotApplicable(FinancialHealthCalculator.creditUtilization(input()));
      expectNotApplicable(FinancialHealthCalculator.creditUtilization(input(cardsSpent: 100)));
      expectNotApplicable(FinancialHealthCalculator.creditUtilization(input(cardsLimit: 100)));
    } );

    test( 'should be not applicable when the cards have no limit', () {
      // Act / Assert
      expectNotApplicable(FinancialHealthCalculator.creditUtilization(input(cardsSpent: 0, cardsLimit: 0)));
    } );

    test( 'should be insufficient data when every card is in a currency without quotation', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.creditUtilization(input(cardsSpent: 0, cardsLimit: 0, isCreditPartial: true)));
    } );

    // Limit 100.000 -> ratio (basis points) = spent / 10.
    final bands = <int, int>{
      0: 10000, 1000: 10000, 1001: 9500, 2000: 9500, 3000: 8500, 4000: 7000, 5000: 5500, 6000: 4000, 7000: 2500,
      8000: 1500, 9000: 500, 9001: 0, 20000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} when ${entry.key / 100}% of the limit is used', () {
        // Act
        final result = FinancialHealthCalculator.creditUtilization(input(cardsSpent: entry.key * 10, cardsLimit: 100000));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.weight, 25);
      } );
    }

    test( 'should treat a negative spent as zero and keep the partial flag', () {
      // Act
      final result = FinancialHealthCalculator.creditUtilization(input(cardsSpent: -500, cardsLimit: 100000, isCreditPartial: true));

      // Assert
      expect(result.score, 10000);
      expect(result.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.highCostDebt', () {
    test( 'should be insufficient data without debts (liabilities are V2)', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.highCostDebt(input()));
      expectInsufficient(FinancialHealthCalculator.highCostDebt(input(highCostDebtBalance: 0)));
      expectInsufficient(FinancialHealthCalculator.highCostDebt(input(totalDebtBalance: 0)));
    } );

    test( 'should score 100 when the total debt is zero', () {
      // Act
      final result = FinancialHealthCalculator.highCostDebt(input(highCostDebtBalance: 0, totalDebtBalance: 0));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 10000);
      expect(result.value, 0);
      expect(result.weight, 35);
    } );

    // Total debt 100.000 -> ratio (basis points) = high cost / 10.
    final bands = <int, int>{
      0: 10000, 1: 9000, 500: 9000, 501: 7500, 1000: 7500, 2000: 5500, 3000: 3500, 5000: 1500, 5001: 0, 10000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} when ${entry.key / 100}% of the debts are high cost', () {
        // Act
        final result = FinancialHealthCalculator.highCostDebt(input(highCostDebtBalance: entry.key * 10, totalDebtBalance: 100000));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
      } );
    }

    test( 'should cap the ratio at 100% and treat a negative balance as zero', () {
      // Act
      final above = FinancialHealthCalculator.highCostDebt(input(highCostDebtBalance: 500000, totalDebtBalance: 100000));
      final negative = FinancialHealthCalculator.highCostDebt(input(highCostDebtBalance: -1, totalDebtBalance: 100000));

      // Assert
      expect(above.value, 10000);
      expect(above.score, 0);
      expect(negative.value, 0);
      expect(negative.score, 10000);
    } );
  } );

  // ------------------------------------------------------------------ wealth

  group( 'FinancialHealthCalculator.netWorthEvolution', () {
    test( 'should be insufficient data without a previous evaluation', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.netWorthEvolution(input(netWorth: 100000)));
    } );

    test( 'should be insufficient data when the previous net worth is zero', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.netWorthEvolution(input(netWorth: 100000, previousNetWorth: 0)));
    } );

    test( 'should be insufficient data when the previous net worth is negative', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.netWorthEvolution(input(netWorth: 100000, previousNetWorth: -100000)));
    } );

    // Previous net worth 1.000.000 -> growth (basis points) = difference / 100.
    final bands = <int, int>{
      5000: 10000, 1500: 10000, 1499: 9000, 1000: 9000, 999: 8000, 500: 8000, 499: 6500, 200: 6500, 199: 5000,
      0: 5000, -1: 3000, -500: 3000, -501: 1500, -1000: 1500, -1001: 0, -10000: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} for a net worth evolution of ${entry.key / 100}%', () {
        // Act
        final result = FinancialHealthCalculator.netWorthEvolution(input(previousNetWorth: 1000000, netWorth: 1000000 + entry.key * 100));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.weight, 40);
      } );
    }

    test( 'should be partial when some currency without quotation was left out', () {
      // Act
      final result = FinancialHealthCalculator.netWorthEvolution(input(previousNetWorth: 1000000, netWorth: 1000000, isNetWorthPartial: true));

      // Assert
      expect(result.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.investmentRate', () {
    test( 'should be insufficient data without history', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.investmentRate(input()));
    } );

    test( 'should be insufficient data without revenue, even with investments', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.investmentRate(input(months: recent(investments: 100000))));
    } );

    // Revenue 1.000.000 -> rate (basis points) = investments / 100.
    final bands = <int, int>{
      2000: 10000, 1999: 9000, 1500: 9000, 1499: 7500, 1000: 7500, 999: 5000, 500: 5000, 499: 2500, 100: 2500, 99: 0, 0: 0,
    };
    for ( final entry in bands.entries ) {
      test( 'should score ${entry.value} for an investment rate of ${entry.key / 100}%', () {
        // Act
        final result = FinancialHealthCalculator.investmentRate(input(months: recent(revenue: 1000000, investments: entry.key * 100)));

        // Assert
        expect(result.value, entry.key);
        expect(result.score, entry.value);
        expect(result.weight, 35);
      } );
    }

    test( 'should treat negative investments as zero and keep the partial flag', () {
      // Act
      final result = FinancialHealthCalculator.investmentRate(input(months: recent(revenue: 1000000, investments: -100, isPartial: true)));

      // Assert
      expect(result.value, 0);
      expect(result.score, 0);
      expect(result.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.diversification', () {
    test( 'should be not applicable without investments', () {
      // Act / Assert
      expectNotApplicable(FinancialHealthCalculator.diversification(input()));
    } );

    final classes = AssetClassEnum.values;
    final table = <int, int>{1: 2000, 2: 4000, 3: 6000, 4: 8000, 5: 10000, 8: 10000};
    for ( final entry in table.entries ) {
      test( 'should score ${entry.value} with ${entry.key} asset classes', () {
        // Act
        final result = FinancialHealthCalculator.diversification(input(assetClasses: classes.take(entry.key).toSet()));

        // Assert
        expect(result.status, IndicatorStatusEnum.calculated);
        expect(result.score, entry.value);
        expect(result.value, entry.key * 100);
        expect(result.weight, 25);
      } );
    }
  } );

  // ------------------------------------------------------------------ planning

  group( 'FinancialHealthCalculator.goalProgress', () {
    test( 'should be not applicable without goals', () {
      // Act / Assert
      expectNotApplicable(FinancialHealthCalculator.goalProgress(input()));
    } );

    test( 'should be insufficient data when no goal could be valued (currency without quotation)', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.goalProgress(input(goalsCount: 2, isGoalPartial: true)));
    } );

    test( 'should be insufficient data when every goal has no target or weight', () {
      // Act / Assert
      expectInsufficient(FinancialHealthCalculator.goalProgress(input(
        goalsCount: 2,
        goals: [( accumulated: 100, target: 0, weight: 3 ), ( accumulated: 100, target: 100, weight: 0 )],
      )));
    } );

    test( 'should weigh the progress by importance', () {
      // Arrange: high (3) at 100% and low (1) at 0% -> 300 / 4 = 75%.
      final result = FinancialHealthCalculator.goalProgress(input(
        goalsCount: 2,
        goals: [( accumulated: 1000, target: 1000, weight: 3 ), ( accumulated: 0, target: 1000, weight: 1 )],
      ));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 7500);
      expect(result.value, 7500);
      expect(result.weight, 60);
    } );

    test( 'should cap each goal at 100% and treat a negative accumulated as zero', () {
      // Arrange: medium (2) at 200% -> 100%; medium (2) negative -> 0% -> 50%.
      final result = FinancialHealthCalculator.goalProgress(input(
        goalsCount: 2,
        goals: [( accumulated: 2000, target: 1000, weight: 2 ), ( accumulated: -500, target: 1000, weight: 2 )],
      ));

      // Assert
      expect(result.score, 5000);
    } );

    test( 'should round the progress half-even and keep the partial flag', () {
      // Arrange: 1 / 3 = 33.33...%.
      final result = FinancialHealthCalculator.goalProgress(input(
        goalsCount: 2,
        isGoalPartial: true,
        goals: [( accumulated: 1, target: 3, weight: 1 )],
      ));

      // Assert
      expect(result.score, 3333);
      expect(result.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.longTermPlanning', () {
    List<MonthlySummaryEntity> withReleases( List<bool> releases ) {
      return [
        for ( var index = 0; index < releases.length; index++ ) month("2026-0${index + 1}", hasReleases: releases[index]),
      ];
    }

    test( 'should be insufficient without goals and without the 3 complete months', () {
      // Act
      final result = FinancialHealthCalculator.longTermPlanning(input());

      // Assert
      expect(result.status, IndicatorStatusEnum.insufficientData);
      expect(result.score, isNull);
    } );

    test( 'should score 0 without any criterion when there is history', () {
      // Act
      final result = FinancialHealthCalculator.longTermPlanning(input(months: withReleases([false, false, false])));

      // Assert
      expect(result.status, IndicatorStatusEnum.calculated);
      expect(result.score, 0);
      expect(result.value, 0);
      expect(result.weight, 40);
    } );

    test( 'should give 25 points for each criterion', () {
      // Act / Assert
      final history = withReleases([false, false, false]);
      expect(FinancialHealthCalculator.longTermPlanning(input(goalsCount: 1)).score, 2500);
      expect(FinancialHealthCalculator.longTermPlanning(input(months: history, hasGoalWithDeadline: true)).score, 2500);
      expect(FinancialHealthCalculator.longTermPlanning(input(months: history, hasContributionGoal: true)).score, 2500);
      expect(FinancialHealthCalculator.longTermPlanning(input(months: withReleases([true, true, true]))).score, 2500);
    } );

    test( 'should score 100 with every criterion', () {
      // Act
      final result = FinancialHealthCalculator.longTermPlanning(input(
        goalsCount: 1,
        hasGoalWithDeadline: true,
        hasContributionGoal: true,
        months: withReleases([false, true, true, true]),
      ));

      // Assert
      expect(result.score, 10000);
    } );

    test( 'should require releases in each of the last 3 complete months', () {
      // Act / Assert
      expect(FinancialHealthCalculator.longTermPlanning(input(months: withReleases([true, true, false]))).score, 0);
      expect(FinancialHealthCalculator.longTermPlanning(input(goalsCount: 1, months: withReleases([true, true]))).score, 2500);
      expect(FinancialHealthCalculator.longTermPlanning(input(goalsCount: 1, months: [
        ...withReleases([true, true]),
        month("2026-03", hasReleases: true, categoriesCount: 0),
      ])).score, 2500);
    } );
  } );

  // ------------------------------------------------------------------ aggregation

  IndicatorResultEntity result( FinancialHealthIndicatorEnum indicator, { IndicatorStatusEnum status = IndicatorStatusEnum.calculated, int? score }) {
    return IndicatorResultEntity(
      indicator: indicator,
      status: status,
      weight: FinancialHealthMatrix.indicatorWeights[indicator] ?? 0,
      score: score,
    );
  }

  PillarResultEntity pillar( FinancialHealthPillarEnum pillar, int? score ) {
    return PillarResultEntity(pillar: pillar, weight: FinancialHealthMatrix.pillarWeights[pillar] ?? 0, indicators: const [], score: score);
  }

  group( 'FinancialHealthCalculator.pillarResult', () {
    test( 'should average the indicators by their weights', () {
      // Arrange: (10000 x 40 + 5000 x 35 + 2000 x 25) / 100 = 6250.
      final indicators = [
        result(FinancialHealthIndicatorEnum.emergencyReserve, score: 10000),
        result(FinancialHealthIndicatorEnum.reserveCoverage, score: 5000),
        result(FinancialHealthIndicatorEnum.incomeStability, score: 2000),
      ];

      // Act
      final pillarResult = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.security, indicators);

      // Assert
      expect(pillarResult.score, 6250);
      expect(pillarResult.weight, 25);
      expect(pillarResult.indicators, indicators);
    } );

    test( 'should redistribute the weight of not applicable and insufficient indicators (normalization)', () {
      // Arrange: credit = (10000 x 40 + 0 x 35) / 75 = 5333.33 -> 5333; control = (0 x 40 + 10000 x 35) / 75 = 4666.67 -> 4667.
      final indicators = [
        result(FinancialHealthIndicatorEnum.debtRatio, score: 10000),
        result(FinancialHealthIndicatorEnum.creditUtilization, status: IndicatorStatusEnum.notApplicable),
        result(FinancialHealthIndicatorEnum.highCostDebt, score: 0),
      ];
      final withInsufficient = [
        result(FinancialHealthIndicatorEnum.expenseRatio, score: 0),
        result(FinancialHealthIndicatorEnum.budgetCompliance, score: 10000),
        result(FinancialHealthIndicatorEnum.savingsRate, status: IndicatorStatusEnum.insufficientData),
      ];

      // Act
      final credit = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.credit, indicators);
      final control = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.control, withInsufficient);

      // Assert
      expect(credit.score, 5333);
      expect(control.score, 4667);
    } );

    test( 'should never turn an error or insufficient indicator into zero', () {
      // Arrange
      final indicators = [
        result(FinancialHealthIndicatorEnum.goalProgress, status: IndicatorStatusEnum.error, score: 0),
        result(FinancialHealthIndicatorEnum.longTermPlanning, score: 10000),
      ];

      // Act
      final planning = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.planning, indicators);

      // Assert
      expect(planning.score, 10000);
      expect(planning.isPartial, isTrue);
    } );

    test( 'should be pending when no indicator was calculated', () {
      // Act
      final pending = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.credit, [
        result(FinancialHealthIndicatorEnum.debtRatio, status: IndicatorStatusEnum.insufficientData),
        result(FinancialHealthIndicatorEnum.creditUtilization, status: IndicatorStatusEnum.notApplicable),
      ]);
      final empty = FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.credit, const []);

      // Assert
      expect(pending.isPending, isTrue);
      expect(pending.score, isNull);
      expect(empty.isPending, isTrue);
    } );
  } );

  group( 'FinancialHealthCalculator.overallScore', () {
    test( 'should weigh the five pillars (25/25/20/20/10) and round to whole points', () {
      // Arrange: (8000 x 25 + 6000 x 25 + 5000 x 20 + 7000 x 20 + 9000 x 10) / 100 = 6800.
      final pillars = [
        pillar(FinancialHealthPillarEnum.security, 8000),
        pillar(FinancialHealthPillarEnum.control, 6000),
        pillar(FinancialHealthPillarEnum.credit, 5000),
        pillar(FinancialHealthPillarEnum.wealth, 7000),
        pillar(FinancialHealthPillarEnum.planning, 9000),
      ];

      // Act / Assert
      expect(FinancialHealthCalculator.overallScore(pillars), 68);
    } );

    test( 'should round the overall score to the nearest integer', () {
      // Act / Assert
      expect(FinancialHealthCalculator.overallScore([pillar(FinancialHealthPillarEnum.security, 7449)]), 74);
      expect(FinancialHealthCalculator.overallScore([pillar(FinancialHealthPillarEnum.security, 7450)]), 75);
      expect(FinancialHealthCalculator.overallScore([pillar(FinancialHealthPillarEnum.security, 0)]), 0);
      expect(FinancialHealthCalculator.overallScore([pillar(FinancialHealthPillarEnum.security, 10000)]), 100);
    } );

    test( 'should renormalize the weights over the pillars with a score when some are pending', () {
      // Arrange: (10000 x 25 + 0 x 25) / 50 = 5000.
      final pillars = [
        pillar(FinancialHealthPillarEnum.security, 10000),
        pillar(FinancialHealthPillarEnum.control, 0),
        pillar(FinancialHealthPillarEnum.credit, null),
        pillar(FinancialHealthPillarEnum.wealth, null),
        pillar(FinancialHealthPillarEnum.planning, null),
      ];

      // Act / Assert
      expect(FinancialHealthCalculator.overallScore(pillars), 50);
    } );

    test( 'should have no score when every pillar is pending', () {
      // Act / Assert
      expect(FinancialHealthCalculator.overallScore([pillar(FinancialHealthPillarEnum.security, null)]), isNull);
      expect(FinancialHealthCalculator.overallScore(const []), isNull);
    } );
  } );

  group( 'FinancialHealthCalculator.dataConfidence', () {
    test( 'should be 0 without indicators', () {
      // Act / Assert
      expect(FinancialHealthCalculator.dataConfidence(const []), 0);
      expect(FinancialHealthCalculator.dataConfidence([pillar(FinancialHealthPillarEnum.security, null)]), 0);
    } );

    test( 'should count calculated and not applicable indicators by the matrix weight, truncated', () {
      // Arrange: security (25) x [40 calculated, 35 not applicable, 25 insufficient] -> 75%;
      // planning (10) x [60 error, 40 calculated] -> 40%. (25 x 75 + 10 x 40) / (25 x 100 + 10 x 100) = 65.
      final pillars = [
        FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.security, [
          result(FinancialHealthIndicatorEnum.emergencyReserve, score: 0),
          result(FinancialHealthIndicatorEnum.reserveCoverage, status: IndicatorStatusEnum.notApplicable),
          result(FinancialHealthIndicatorEnum.incomeStability, status: IndicatorStatusEnum.insufficientData),
        ]),
        FinancialHealthCalculator.pillarResult(FinancialHealthPillarEnum.planning, [
          result(FinancialHealthIndicatorEnum.goalProgress, status: IndicatorStatusEnum.error),
          result(FinancialHealthIndicatorEnum.longTermPlanning, score: 0),
        ]),
      ];

      // Act / Assert
      expect(FinancialHealthCalculator.dataConfidence(pillars), 65);
    } );
  } );

  // ------------------------------------------------------------------ evaluate

  group( 'FinancialHealthCalculator.evaluate', () {
    test( 'should score 100 (very good) and be complete when every indicator is excellent', () {
      // Act
      final evaluation = FinancialHealthCalculator.evaluate(perfectInput(), evaluatedAt: evaluatedAt, coinAcronym: "BRL");

      // Assert
      expect(evaluation.score, 100);
      expect(evaluation.level, FinancialHealthLevelEnum.veryGood);
      expect(evaluation.isComplete, isTrue);
      expect(evaluation.dataConfidence, 100);
      expect(evaluation.pillars.map((pillar) => pillar.pillar), FinancialHealthPillarEnum.values);
      expect(evaluation.pillars.every((pillar) => pillar.score == 10000), isTrue);
      expect(evaluation.pillars.expand((pillar) => pillar.indicators), hasLength(14));
      expect(evaluation.strengths, hasLength(FinancialHealthMatrix.maxHighlights));
      expect(evaluation.improvements, isEmpty);
      expect(evaluation.recommendations, isEmpty);
      expect(evaluation.netWorth, 1200000);
      expect(evaluation.coinAcronym, "BRL");
      expect(evaluation.evaluatedAt, evaluatedAt);
      expect(evaluation.matrixVersion, FinancialHealthMatrix.version);
    } );

    test( 'should group each indicator under its own pillar', () {
      // Act
      final evaluation = FinancialHealthCalculator.evaluate(perfectInput(), evaluatedAt: evaluatedAt, coinAcronym: "BRL");

      // Assert
      for ( final pillar in evaluation.pillars ) {
        expect(pillar.indicators.every((indicator) => indicator.indicator.pillar == pillar.pillar), isTrue);
        expect(pillar.weight, FinancialHealthMatrix.pillarWeights[pillar.pillar]);
      }
    } );

    test( 'should be incomplete with a renormalized score when the credit pillar is pending (no card, no debts)', () {
      // Arrange
      final perfect = perfectInput();
      final noCredit = input(
        months: perfect.completedMonths,
        reserveAmount: perfect.reserveAmount,
        assetClasses: perfect.assetClasses,
        netWorth: perfect.netWorth,
        previousNetWorth: perfect.previousNetWorth,
        goals: perfect.goals,
        goalsCount: perfect.goalsCount,
        hasGoalWithDeadline: true,
        hasContributionGoal: true,
      );

      // Act
      final evaluation = FinancialHealthCalculator.evaluate(noCredit, evaluatedAt: evaluatedAt, coinAcronym: "BRL");

      // Assert: debts (20 x 40 + 20 x 35) are missing from the confidence; the card is not applicable.
      expect(evaluation.isComplete, isFalse);
      expect(evaluation.score, 100);
      expect(evaluation.level, FinancialHealthLevelEnum.veryGood);
      expect(evaluation.dataConfidence, 85);
      expect(evaluation.pillars.firstWhere((pillar) => pillar.pillar == FinancialHealthPillarEnum.credit).isPending, isTrue);
    } );

    test( 'should handle a user without any data (no history, no debts, no card, no investments, no goals)', () {
      // Act
      final evaluation = FinancialHealthCalculator.evaluate(input(), evaluatedAt: evaluatedAt, coinAcronym: "BRL");
      final indicators = { for ( final indicator in evaluation.pillars.expand((pillar) => pillar.indicators) ) indicator.indicator: indicator };

      // Assert
      expect(indicators[FinancialHealthIndicatorEnum.debtRatio]?.status, IndicatorStatusEnum.insufficientData);
      expect(indicators[FinancialHealthIndicatorEnum.highCostDebt]?.status, IndicatorStatusEnum.insufficientData);
      expect(indicators[FinancialHealthIndicatorEnum.creditUtilization]?.status, IndicatorStatusEnum.notApplicable);
      expect(indicators[FinancialHealthIndicatorEnum.diversification]?.status, IndicatorStatusEnum.notApplicable);
      expect(indicators[FinancialHealthIndicatorEnum.goalProgress]?.status, IndicatorStatusEnum.notApplicable);
      for ( final indicator in [
        FinancialHealthIndicatorEnum.emergencyReserve, FinancialHealthIndicatorEnum.reserveCoverage, FinancialHealthIndicatorEnum.incomeStability,
        FinancialHealthIndicatorEnum.expenseRatio, FinancialHealthIndicatorEnum.budgetCompliance, FinancialHealthIndicatorEnum.savingsRate,
        FinancialHealthIndicatorEnum.netWorthEvolution, FinancialHealthIndicatorEnum.investmentRate,
      ] ) {
        expect(indicators[indicator]?.status, IndicatorStatusEnum.insufficientData, reason: indicator.key);
      }

      // Missing data is never a low score: no pillar has a score, so there is no score at all.
      expect(indicators[FinancialHealthIndicatorEnum.longTermPlanning]?.status, IndicatorStatusEnum.insufficientData);
      expect(evaluation.isComplete, isFalse);
      expect(evaluation.score, isNull);
      expect(evaluation.level, isNull);
      // card (20 x 25) + diversification (20 x 25) + goal progress (10 x 60) = 1600 of 10000.
      expect(evaluation.dataConfidence, 16);
      expect(evaluation.strengths, isEmpty);
      expect(evaluation.improvements, isEmpty);
      expect(evaluation.recommendations, [FinancialHealthInsights.firstContributions]);
    } );

    test( 'should classify the evaluation by the rounded score', () {
      // Arrange: security only -> reserve 50% (40), coverage 3 months 60 (35), planning 25.
      final evaluation = FinancialHealthCalculator.evaluate(
        input(currentEssentialSpent: 100000, reserveAmount: 300000, goalsCount: 1, goals: [( accumulated: 0, target: 100, weight: 1 )]),
        evaluatedAt: evaluatedAt,
        coinAcronym: "USD",
      );

      // Assert: security = (5000 x 40 + 6000 x 35) / 75 = 5466.67 -> 5467; planning = (0 x 60 + 2500 x 40) / 100 = 1000;
      // overall = (5467 x 25 + 1000 x 10) / 35 = 4190.7 -> 42.
      expect(evaluation.score, 42);
      expect(evaluation.level, FinancialHealthLevelEnum.bad);
      expect(evaluation.coinAcronym, "USD");
    } );

    test( 'should have no score and no level when every pillar is pending', () {
      // This cannot happen through evaluate (the long term planning is always calculated), so the
      // aggregation is checked directly.
      expect(FinancialHealthCalculator.overallScore([
        for ( final pillarEnum in FinancialHealthPillarEnum.values ) pillar(pillarEnum, null),
      ]), isNull);
    } );

    test( 'should keep every score between 0 and 100 in the worst situation', () {
      // Arrange
      final worst = input(
        months: [
          for ( var index = 0; index < 6; index++ )
            month("2026-0${index + 4}", revenue: index.isEven ? 1000000 : 1, essential: 3000000, nonEssential: 3000000, withLimit: 5, hasReleases: index.isEven),
        ],
        reserveAmount: -99999999999999,
        cardsSpent: 99999999999999,
        cardsLimit: 1,
        monthlyDebtInstallments: 99999999999999,
        highCostDebtBalance: 99999999999999,
        totalDebtBalance: 1,
        assetClasses: {AssetClassEnum.crypto},
        netWorth: -99999999999999,
        previousNetWorth: 1,
        goals: [( accumulated: -99999999999999, target: 1, weight: 3 )],
        goalsCount: 1,
        hasGoalWithoutDeadline: true,
      );

      // Act
      final evaluation = FinancialHealthCalculator.evaluate(worst, evaluatedAt: evaluatedAt, coinAcronym: "BRL");
      final indicators = evaluation.pillars.expand((pillar) => pillar.indicators);

      // Assert
      for ( final indicator in indicators.where((indicator) => indicator.isCalculated) ) {
        expect(indicator.score, inInclusiveRange(0, 10000), reason: indicator.indicator.key);
      }
      for ( final pillar in evaluation.pillars ) {
        expect(pillar.score, inInclusiveRange(0, 10000), reason: pillar.pillar.key);
      }
      expect(evaluation.score, inInclusiveRange(0, 100));
      expect(evaluation.isComplete, isTrue);
      expect(evaluation.level, FinancialHealthLevelEnum.bad);
      expect(evaluation.strengths, isEmpty);
      expect(evaluation.improvements, hasLength(FinancialHealthMatrix.maxHighlights));
      expect(evaluation.recommendations, containsAll([
        FinancialHealthInsights.buildReserve,
        FinancialHealthInsights.reviewExpenses,
        FinancialHealthInsights.expensesOverRevenue,
        FinancialHealthInsights.reduceCardBalance,
        FinancialHealthInsights.payHighCostDebt,
        FinancialHealthInsights.firstContributions,
        FinancialHealthInsights.reviewDistribution,
        FinancialHealthInsights.setGoalDeadlines,
      ]));
    } );

    test( 'should flag the partial indicators when currencies without quotation were left out', () {
      // Arrange
      final perfect = perfectInput();
      final partial = input(
        months: [for ( final summary in perfect.completedMonths ) month(summary.monthKey, revenue: 1000000, essential: 200000, investments: 200000, withLimit: 1, withinLimit: 1, isPartial: true)],
        reserveAmount: perfect.reserveAmount,
        cardsSpent: 0,
        cardsLimit: 100000,
        isCreditPartial: true,
        netWorth: perfect.netWorth,
        previousNetWorth: perfect.previousNetWorth,
        isNetWorthPartial: true,
        goals: perfect.goals,
        goalsCount: 2,
        isGoalPartial: true,
      );

      // Act
      final evaluation = FinancialHealthCalculator.evaluate(partial, evaluatedAt: evaluatedAt, coinAcronym: "BRL");
      final partialIndicators = evaluation.pillars.expand((pillar) => pillar.indicators).where((indicator) => indicator.isPartial).map((indicator) => indicator.indicator);

      // Assert
      expect(partialIndicators, unorderedEquals([
        FinancialHealthIndicatorEnum.expenseRatio,
        FinancialHealthIndicatorEnum.savingsRate,
        FinancialHealthIndicatorEnum.creditUtilization,
        FinancialHealthIndicatorEnum.netWorthEvolution,
        FinancialHealthIndicatorEnum.investmentRate,
        FinancialHealthIndicatorEnum.goalProgress,
      ]));
    } );
  } );
}
