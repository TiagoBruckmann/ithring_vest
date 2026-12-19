import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';

void main() {
  FinancialHealthInput build({ int reserveMonths = 6, int netWorth = 0, Set<AssetClassEnum> assetClasses = const {} }) {
    return FinancialHealthInput(completedMonths: const [], reserveMonths: reserveMonths, netWorth: netWorth, assetClasses: assetClasses);
  }

  group( 'FinancialHealthInput', () {
    test( 'should default to "no data" for the optional values', () {
      // Act
      final input = build();

      // Assert
      expect(input.currentEssentialSpent, 0);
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

    test( 'should compare by value', () {
      // Act / Assert
      expect(build(), build());
      expect(build(), isNot(build(reserveMonths: 3)));
      expect(build(), isNot(build(netWorth: 1)));
      expect(build(), isNot(build(assetClasses: {AssetClassEnum.stocks})));
    } );
  } );
}
