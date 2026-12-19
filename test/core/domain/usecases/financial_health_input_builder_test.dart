import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_input_builder.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/quote_helpers.dart';

/// Money in minor units (value x 100). USD -> BRL is quoted at 5.00; EUR has no quotation.
void main() {
  const aggregator = AccountAggregator();
  final quotes = QuoteSnapshot(rates: [buildRate("USD", "BRL", "5"), buildRate("BRL", "USD", "0.2")], updatedAt: quoteTime);
  const eur = CoinEntity(name: "coins.EUR", acronym: "EUR", symbol: "€", thousandSeparator: ".", decimalSeparator: ",", decimalPlaces: 2);

  GoalEntity goal({
    String id = "goal",
    String accountId = "account",
    int targetAmount = 100000,
    GoalImportanceEnum importance = GoalImportanceEnum.medium,
    String coinAcronym = "BRL",
    int monthlyContribution = 0,
    DateTime? deadline,
  }) {
    return GoalEntity(
      id: id,
      name: "Goal $id",
      accountId: accountId,
      targetAmount: targetAmount,
      importance: importance,
      coinAcronym: coinAcronym,
      coinSymbol: "x",
      thousandSeparator: ".",
      decimalSeparator: ",",
      decimalPlaces: 2,
      monthlyContribution: monthlyContribution,
      deadline: deadline,
    );
  }

  FinancialHealthRecordEntity record( String monthKey, int netWorth, { String coinAcronym = "BRL" }) {
    return FinancialHealthRecordEntity(
      monthKey: monthKey,
      evaluation: FinancialHealthEvaluationEntity(
        score: 50,
        level: null,
        isComplete: false,
        dataConfidence: 50,
        pillars: const [],
        netWorth: netWorth,
        coinAcronym: coinAcronym,
        evaluatedAt: DateTime.utc(2026),
        matrixVersion: 1,
      ),
    );
  }

  FinancialHealthInput build({
    List<AccountEntity> accounts = const [],
    List<CardEntity> cards = const [],
    List<GoalEntity> goals = const [],
    List<MonthlySummaryEntity> completedMonths = const [],
    List<FinancialHealthRecordEntity> history = const [],
    int currentEssentialSpent = 0,
    int reserveMonths = 6,
    QuoteSnapshot? snapshot,
  }) {
    return FinancialHealthInputBuilder.build(
      userCoinAcronym: "BRL",
      reserveMonths: reserveMonths,
      currentMonthKey: "2026-11",
      accounts: aggregator.buildHierarchy(accounts, quotes: snapshot ?? quotes),
      cards: cards,
      goals: goals,
      completedMonths: completedMonths,
      currentEssentialSpent: currentEssentialSpent,
      history: history,
      quotes: snapshot ?? quotes,
    );
  }

  group( 'FinancialHealthInputBuilder.build', () {
    test( 'should pass the months, the current essential expenses and the reserve setting through', () {
      // Arrange
      final months = [
        const MonthlySummaryEntity(monthKey: "2026-10", revenue: 100, essentialSpent: 10, nonEssentialSpent: 5, coinAcronym: "BRL"),
      ];

      // Act
      final input = build(completedMonths: months, currentEssentialSpent: 4321, reserveMonths: 3);

      // Assert
      expect(input.completedMonths, months);
      expect(input.currentEssentialSpent, 4321);
      expect(input.reserveMonths, 3);
    } );

    test( 'should have no reserve, no card, no debts, no investments and no goals for an empty user', () {
      // Act
      final input = build();

      // Assert
      expect(input.reserveAmount, 0);
      expect(input.cardsSpent, isNull);
      expect(input.cardsLimit, isNull);
      expect(input.isCreditPartial, isFalse);
      expect(input.monthlyDebtInstallments, isNull);
      expect(input.highCostDebtBalance, isNull);
      expect(input.totalDebtBalance, isNull);
      expect(input.assetClasses, isEmpty);
      expect(input.netWorth, 0);
      expect(input.isNetWorthPartial, isFalse);
      expect(input.previousNetWorth, isNull);
      expect(input.goals, isEmpty);
      expect(input.goalsCount, 0);
      expect(input.isGoalPartial, isFalse);
      expect(input.hasGoalWithDeadline, isFalse);
      expect(input.hasGoalWithoutDeadline, isFalse);
      expect(input.hasContributionGoal, isFalse);
    } );

    group( 'reserve', () {
      test( 'should use the emergency reserve account, even as a child account', () {
        // Arrange
        final accounts = [
          buildAccount(id: "father", amount: 100000),
          buildAccount(id: "reserve", father: "father", amount: 250000, typeAccount: AccountEntity.emergencyReserveType),
        ];

        // Act
        final input = build(accounts: accounts);

        // Assert
        expect(input.reserveAmount, 250000);
      } );

      test( 'should convert a reserve in another currency to the user currency', () {
        // Arrange
        final accounts = [buildAccount(id: "reserve", amount: 10000, coin: usd, typeAccount: AccountEntity.emergencyReserveType)];

        // Act
        final input = build(accounts: accounts);

        // Assert: USD 100.00 x 5 = R$ 500,00.
        expect(input.reserveAmount, 50000);
      } );

      test( 'should have no reserve value when its currency has no quotation', () {
        // Arrange
        final accounts = [buildAccount(id: "reserve", amount: 10000, coin: eur, typeAccount: AccountEntity.emergencyReserveType)];

        // Act
        final input = build(accounts: accounts);

        // Assert
        expect(input.reserveAmount, isNull);
      } );
    } );

    group( 'credit', () {
      test( 'should sum spent and limit of the active cards only', () {
        // Arrange
        final cards = [
          buildCard(id: "a"),
          buildCard(id: "b", valueLimit: 50000, valueSpent: 5000),
          buildCard(id: "blocked", valueLimit: 900000, valueSpent: 900000, isActive: false),
        ];

        // Act
        final input = build(cards: cards);

        // Assert
        expect(input.cardsSpent, 30000);
        expect(input.cardsLimit, 150000);
        expect(input.isCreditPartial, isFalse);
      } );

      test( 'should have no card data when every card is blocked', () {
        // Act
        final input = build(cards: [buildCard(isActive: false)]);

        // Assert
        expect(input.cardsSpent, isNull);
        expect(input.cardsLimit, isNull);
        expect(input.isCreditPartial, isFalse);
      } );

      test( 'should convert cards in other currencies and leave out the ones without quotation', () {
        // Arrange
        final cards = [
          buildCard(id: "brl", valueSpent: 10000),
          buildCard(id: "usd", valueLimit: 20000, valueSpent: 2000, coin: usd),
          buildCard(id: "eur", valueLimit: 20000, valueSpent: 20000, coin: eur),
        ];

        // Act
        final input = build(cards: cards);

        // Assert: USD 200.00 / 20.00 -> R$ 1.000,00 / 100,00; the EUR card is left out.
        expect(input.cardsSpent, 20000);
        expect(input.cardsLimit, 200000);
        expect(input.isCreditPartial, isTrue);
      } );

      test( 'should be partial with zero totals when no active card can be converted', () {
        // Act
        final input = build(cards: [buildCard(coin: eur)]);

        // Assert
        expect(input.cardsSpent, 0);
        expect(input.cardsLimit, 0);
        expect(input.isCreditPartial, isTrue);
      } );
    } );

    group( 'net worth and asset classes', () {
      test( 'should sum every active account converted to the user currency', () {
        // Arrange
        final accounts = [
          buildAccount(id: "checking", amount: 100000, isDefault: true),
          buildAccount(id: "child", father: "checking", amount: 50000),
          buildAccount(id: "usd", amount: 10000, coin: usd),
          buildAccount(id: "negative", amount: -20000),
        ];

        // Act
        final input = build(accounts: accounts);

        // Assert: 1.000 + 500 + (USD 100 x 5) - 200 = 1.800,00.
        expect(input.netWorth, 180000);
        expect(input.isNetWorthPartial, isFalse);
      } );

      test( 'should leave out the accounts in a currency without quotation and flag it as partial', () {
        // Arrange
        final accounts = [buildAccount(id: "checking", amount: 100000), buildAccount(id: "eur", amount: 99999, coin: eur)];

        // Act
        final input = build(accounts: accounts);

        // Assert
        expect(input.netWorth, 100000);
        expect(input.isNetWorthPartial, isTrue);
      } );

      test( 'should collect the classes of the investment accounts with value, children included', () {
        // Arrange
        final accounts = [
          buildAccount(id: "broker"),
          buildAsset(father: "broker"),
          buildAsset(id: "stock_2"),
          buildAccount(id: "fii", amount: 1000, isInvestmentAccount: true, typeAccount: "default_type_account.fii"),
          buildAccount(id: "cdi", amount: 1000, isInvestmentAccount: true, typeAccount: "default_type_account.cdi"),
          buildAccount(id: "empty_etf", isInvestmentAccount: true, typeAccount: "default_type_account.etf"),
          buildAccount(id: "savings", amount: 1000, isInvestmentAccount: true, typeAccount: "default_type_account.savings"),
          buildAccount(id: "bdr_not_investment", amount: 1000, typeAccount: "default_type_account.bdr"),
        ];

        // Act
        final input = build(accounts: accounts);

        // Assert: the empty ETF, the savings type and the non-investment account have no class.
        expect(input.assetClasses, {AssetClassEnum.stocks, AssetClassEnum.realEstateFunds, AssetClassEnum.fixedIncome});
      } );
    } );

    group( 'previous net worth', () {
      test( 'should use the history to find the previous net worth', () {
        // Act
        final input = build(history: [record("2026-07", 500000)]);

        // Assert
        expect(input.previousNetWorth, 500000);
      } );
    } );

    group( 'goals', () {
      test( 'should value the goals by the linked accounts and keep the importance weight', () {
        // Arrange
        final accounts = [buildAccount(id: "trip", amount: 30000), buildAccount(id: "house", amount: 10000, coin: usd)];
        final goals = [
          goal(id: "trip", accountId: "trip", importance: GoalImportanceEnum.high, deadline: DateTime.utc(2027)),
          goal(id: "house", accountId: "house", targetAmount: 1000000, importance: GoalImportanceEnum.low, monthlyContribution: 5000),
        ];

        // Act
        final input = build(accounts: accounts, goals: goals);

        // Assert: USD 100.00 x 5 = R$ 500,00 for the BRL goal.
        expect(input.goals, [
          ( accumulated: 30000, target: 100000, weight: 3 ),
          ( accumulated: 50000, target: 1000000, weight: 1 ),
        ]);
        expect(input.goalsCount, 2);
        expect(input.isGoalPartial, isFalse);
        expect(input.hasGoalWithDeadline, isTrue);
        expect(input.hasGoalWithoutDeadline, isTrue);
        expect(input.hasContributionGoal, isTrue);
      } );

      test( 'should leave out goals whose account is inactive or has no quotation and flag them as partial', () {
        // Arrange
        final accounts = [buildAccount(id: "eur", amount: 10000, coin: eur)];
        final goals = [
          goal(id: "missing", accountId: "blocked_account", deadline: DateTime.utc(2027)),
          goal(id: "eur", accountId: "eur", deadline: DateTime.utc(2027)),
        ];

        // Act
        final input = build(accounts: accounts, goals: goals);

        // Assert
        expect(input.goals, isEmpty);
        expect(input.goalsCount, 2);
        expect(input.isGoalPartial, isTrue);
        expect(input.hasGoalWithDeadline, isTrue);
        expect(input.hasGoalWithoutDeadline, isFalse);
        expect(input.hasContributionGoal, isFalse);
      } );
    } );
  } );

  group( 'FinancialHealthInputBuilder.previousNetWorth', () {
    test( 'should take the oldest record between 3 and 6 months before the current month', () {
      // Arrange
      final history = [
        record("2026-09", 900000),
        record("2026-08", 800000),
        record("2026-05", 500000),
        record("2026-04", 400000),
        record("2026-11", 1100000),
      ];

      // Act
      final previous = FinancialHealthInputBuilder.previousNetWorth(history, currentMonthKey: "2026-11", coinAcronym: "BRL");

      // Assert: May is 6 months before November; April is too old and September too recent.
      expect(previous, 500000);
    } );

    test( 'should accept a record exactly 3 months old', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.previousNetWorth([record("2026-08", 800000)], currentMonthKey: "2026-11", coinAcronym: "BRL"), 800000);
    } );

    test( 'should ignore records in another currency', () {
      // Arrange
      final history = [record("2026-06", 600000, coinAcronym: "USD"), record("2026-07", 700000)];

      // Act / Assert
      expect(FinancialHealthInputBuilder.previousNetWorth(history, currentMonthKey: "2026-11", coinAcronym: "BRL"), 700000);
      expect(FinancialHealthInputBuilder.previousNetWorth([record("2026-06", 600000, coinAcronym: "USD")], currentMonthKey: "2026-11", coinAcronym: "BRL"), isNull);
    } );

    test( 'should be null without records in the window', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.previousNetWorth(const [], currentMonthKey: "2026-11", coinAcronym: "BRL"), isNull);
      expect(FinancialHealthInputBuilder.previousNetWorth([record("2026-09", 1), record("2026-04", 2)], currentMonthKey: "2026-11", coinAcronym: "BRL"), isNull);
    } );

    test( 'should cross the year boundary', () {
      // Act / Assert: September 2025 is 4 months before January 2026.
      expect(FinancialHealthInputBuilder.previousNetWorth([record("2025-09", 123)], currentMonthKey: "2026-01", coinAcronym: "BRL"), 123);
    } );
  } );

  group( 'FinancialHealthInputBuilder.monthsBetween', () {
    test( 'should count the months between two month keys', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.monthsBetween("2026-05", "2026-11"), 6);
      expect(FinancialHealthInputBuilder.monthsBetween("2025-11", "2026-02"), 3);
      expect(FinancialHealthInputBuilder.monthsBetween("2026-11", "2026-11"), 0);
    } );

    test( 'should be negative when the first month is after the second', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.monthsBetween("2026-12", "2026-11"), -1);
      expect(FinancialHealthInputBuilder.monthsBetween("2027-01", "2026-11"), -2);
    } );
  } );

  group( 'FinancialHealthInputBuilder.goalAccumulated', () {
    test( 'should use the account value when it has no children', () {
      // Arrange
      final accounts = [buildAccount(amount: 12345)];

      // Act / Assert
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(), accounts), 12345);
    } );

    test( 'should use the total of a father account with its children', () {
      // Arrange
      final hierarchy = aggregator.buildHierarchy([
        buildAccount(amount: 10000),
        buildAccount(id: "child", father: "account", amount: 5000),
        buildAsset(id: "asset", father: "account", amount: 2000),
      ]);
      final flat = aggregator.flatten(hierarchy);

      // Act / Assert
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(), flat), 17000);
    } );

    test( 'should be null when the account is not among the active accounts', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(accountId: "other"), [buildAccount()]), isNull);
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(), const []), isNull);
    } );

    test( 'should convert the value to the goal currency', () {
      // Arrange
      final accounts = [buildAccount(amount: 50000)];

      // Act / Assert: R$ 500,00 x 0.2 = USD 100.00.
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(coinAcronym: "USD"), accounts, quotes: quotes), 10000);
    } );

    test( 'should be null without quotation to the goal currency', () {
      // Arrange
      final accounts = [buildAccount(amount: 50000)];

      // Act / Assert
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(coinAcronym: "USD"), accounts), isNull);
      expect(FinancialHealthInputBuilder.goalAccumulated(goal(coinAcronym: "EUR"), accounts, quotes: quotes), isNull);
    } );
  } );

  group( 'FinancialHealthInputBuilder.goalProgress', () {
    test( 'should be the progress in basis points, truncated', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.goalProgress(goal(), 25000), 2500);
      expect(FinancialHealthInputBuilder.goalProgress(goal(targetAmount: 3), 1), 3333);
      expect(FinancialHealthInputBuilder.goalProgress(goal(targetAmount: 3), 2), 6666);
    } );

    test( 'should cap the progress at 100%', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.goalProgress(goal(), 100000), 10000);
      expect(FinancialHealthInputBuilder.goalProgress(goal(), 250000), 10000);
    } );

    test( 'should be 0 without target or without accumulated value', () {
      // Act / Assert
      expect(FinancialHealthInputBuilder.goalProgress(goal(targetAmount: 0), 100000), 0);
      expect(FinancialHealthInputBuilder.goalProgress(goal(targetAmount: -1), 100000), 0);
      expect(FinancialHealthInputBuilder.goalProgress(goal(), 0), 0);
      expect(FinancialHealthInputBuilder.goalProgress(goal(), -100), 0);
    } );
  } );
}
