import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/usecases/release_balance_calculator.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';

void main() {
  group( 'ReleaseBalanceCalculator.usedPercentage', () {
    test( 'should return the spent share of the limit in the x100 scale', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.usedPercentage(25000, 100000), 2500);
      expect(ReleaseBalanceCalculator.usedPercentage(0, 100000), 0);
    } );

    test( 'should truncate the fraction (no rounding up)', () {
      // 1/3 = 33,333...%
      expect(ReleaseBalanceCalculator.usedPercentage(1, 3), 3333);
    } );

    test( 'should keep the real value above 100%', () {
      expect(ReleaseBalanceCalculator.usedPercentage(150000, 100000), 15000);
    } );

    test( 'should be zero without a limit', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.usedPercentage(5000, 0), 0);
      expect(ReleaseBalanceCalculator.usedPercentage(5000, -1), 0);
    } );

    test( 'should not overflow with the maximum amount', () {
      // 999.999.999.999,99 of the same limit = 100%.
      expect(ReleaseBalanceCalculator.usedPercentage(99999999999999, 99999999999999), 10000);
    } );
  } );

  group( 'ReleaseBalanceCalculator.balanceAfter', () {
    final account = sampleAccount();
    final card = sampleCard();

    test( 'should subtract an expense from the account balance, allowing a negative result', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 50000, account: account), 100000);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 200000, account: account), -50000);
    } );

    test( 'should use the available card limit for an expense paid with credit', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 25000, account: account, card: card), 350000);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 400000, card: card), -25000);
    } );

    test( 'should add a revenue and subtract a transfer', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.revenue, amount: 10000, account: account, card: card), 160000);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.transfer, amount: 10000, account: account), 140000);
    } );

    test( 'should subtract an investment purchase and add a sale', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.investment, amount: 10000, account: account), 140000);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.investment, operation: InvestmentOperationEnum.sell, amount: 10000, account: account), 160000);
    } );

    test( 'should give back the release being edited before applying the new amount', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 5000, account: account, restoredAmount: 3500), 148500);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 5000, card: card, restoredAmount: 3500), 373500);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.revenue, amount: 5000, account: account, restoredAmount: -3500), 151500);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.cardPayment, amount: 5000, account: account), 145000);
    } );

    test( 'should have nothing to show without the account', () {
      // Act / Assert
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.revenue, amount: 10000), isNull);
      expect(ReleaseBalanceCalculator.balanceAfter(type: ReleaseTypeEnum.expense, amount: 0), isNull);
    } );
  } );
}
