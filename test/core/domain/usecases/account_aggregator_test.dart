import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';

void main() {
  const aggregator = AccountAggregator();

  group( 'AccountAggregator.buildHierarchy', () {
    test( 'should attach children to the father and calculate the aggregator at runtime', () {
      final accounts = [
        buildAccount(id: "father", amount: 10000),
        buildAccount(id: "child", father: "father", amount: 2500),
        buildAccount(id: "asset", father: "father", amount: 500, isInvestmentAccount: true),
      ];

      final result = aggregator.buildHierarchy(accounts);

      expect(result, hasLength(1));
      final father = result.single;
      expect(father.accountsChildren.single.id, "child");
      expect(father.investmentChildren.single.id, "asset");
      expect(father.childrenAmount, 2500);
      expect(father.investmentAmount, 500);
      expect(father.totalAmount, 13000);
    } );

    test( 'should keep a child whose father is not visible as an independent account', () {
      final accounts = [
        buildAccount(id: "orphan", father: "blocked_father", amount: 700),
      ];

      final result = aggregator.buildHierarchy(accounts);

      expect(result.single.id, "orphan");
      expect(result.single.totalAmount, 700);
    } );

    test( 'should not create grandchildren', () {
      final accounts = [
        buildAccount(id: "father"),
        buildAccount(id: "child", father: "father"),
        buildAccount(id: "grandchild", father: "child"),
      ];

      final result = aggregator.buildHierarchy(accounts);

      final father = result.firstWhere((account) => account.id == "father");
      expect(father.accountsChildren.map((account) => account.id), ["child"]);
      expect(father.accountsChildren.single.hasChildren, isFalse);
      expect(result.map((account) => account.id), contains("grandchild"));
    } );

    test( 'should only sum children in the same currency as the father', () {
      final accounts = [
        buildAccount(id: "father", amount: 10000),
        buildAccount(id: "usd_child", father: "father", amount: 5000, coin: usd),
      ];

      final father = aggregator.buildHierarchy(accounts).single;

      expect(father.accountsChildren, hasLength(1));
      expect(father.childrenAmount, 0);
      expect(father.totalAmount, 10000);
    } );

    test( 'should order by default account first and then by numeric total', () {
      final accounts = [
        buildAccount(id: "small", amount: 900),
        buildAccount(id: "big", amount: 100000),
        buildAccount(id: "default", amount: 1, isDefault: true),
      ];

      final result = aggregator.buildHierarchy(accounts);

      expect(result.map((account) => account.id), ["default", "big", "small"]);
    } );
  } );

  group( 'AccountAggregator.totalsByCoin ordering', () {
    test( 'should put the user currency first and the other currencies by ISO code', () {
      // Arrange
      const eur = CoinEntity(name: "coins.EUR", acronym: "EUR", symbol: "€", thousandSeparator: ".", decimalSeparator: ",", decimalPlaces: 2);
      final hierarchy = aggregator.buildHierarchy([
        buildAccount(id: "jpy", amount: 100, coin: jpy),
        buildAccount(id: "usd", amount: 200, coin: usd),
        buildAccount(id: "brl", amount: 300),
        buildAccount(id: "eur", amount: 400, coin: eur),
      ]);

      // Act
      final totals = aggregator.totalsByCoin(hierarchy, userCoinAcronym: "BRL");

      // Assert
      expect(totals.map((total) => total.coinAcronym), ["BRL", "EUR", "JPY", "USD"]);
    } );

    test( 'should return no totals without accounts', () {
      // Act / Assert
      expect(aggregator.totalsByCoin([], userCoinAcronym: "BRL"), isEmpty);
    } );
  } );

  group( 'AccountAggregator.totalsByCoin', () {
    test( 'should group fathers and children by currency with the user currency first', () {
      final hierarchy = aggregator.buildHierarchy([
        buildAccount(id: "usd", amount: 3000, coin: usd),
        buildAccount(id: "brl", amount: 10000),
        buildAccount(id: "brl_child", father: "brl", amount: 500),
      ]);

      final totals = aggregator.totalsByCoin(hierarchy, userCoinAcronym: "BRL");

      expect(totals.map((total) => total.coinAcronym), ["BRL", "USD"]);
      expect(totals.first.amount, 10500);
      expect(totals.last.amount, 3000);
    } );
  } );

  group( 'AccountAggregator.findEmergencyReserve', () {
    test( 'should find the reserve by account type, including children', () {
      final hierarchy = aggregator.buildHierarchy([
        buildAccount(id: "father"),
        buildAccount(id: "reserve", father: "father", typeAccount: AccountEntity.emergencyReserveType),
      ]);

      expect(aggregator.findEmergencyReserve(hierarchy)?.id, "reserve");
    } );

    test( 'should not use the account name to find the reserve', () {
      final account = buildAccount(id: "emergency_reserve");

      expect(aggregator.findEmergencyReserve([account]), isNull);
    } );
  } );

  test( 'should be creatable at runtime (DI builds it with a non-const call)', () {
    // Tear-off: a const constructor call is not counted as executed by the coverage.
    const create = AccountAggregator.new;
    expect( create(), isA<AccountAggregator>() );
  } );
}
