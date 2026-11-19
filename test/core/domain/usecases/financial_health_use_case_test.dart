import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/quote_helpers.dart';

/// The formula is still open in docs/product-context.md: these tests pin the current
/// (provisional) behavior agreed with the product owner.
void main() {
  const useCase = FinancialHealthUseCase();
  final user = buildUser();

  CategoryEntity category({ required int spent, bool isRevenue = false, bool isEssential = false, String coinAcronym = "BRL" }) {
    return CategoryEntity("id_$spent", "name", null, isRevenue, isEssential, 0, spent, 0, 2, coinAcronym: coinAcronym, coinSymbol: "x");
  }

  AccountEntity reserve( int amount ) => buildAccount(id: "reserve", amount: amount, typeAccount: AccountEntity.emergencyReserveType);

  group( 'FinancialHealthUseCase.categoryTotals', () {
    test( 'should sum revenue, essential and non-essential separately', () {
      final totals = useCase.categoryTotals([
        category(spent: 100000, isRevenue: true),
        category(spent: 30000, isEssential: true),
        category(spent: 10000),
      ], userCoinAcronym: "BRL");

      expect(totals.revenue, 100000);
      expect(totals.essentialSpent, 30000);
      expect(totals.nonEssentialSpent, 10000);
      expect(totals.expenses, 40000);
    } );

    test( 'should ignore categories in another currency (no quotation yet)', () {
      final totals = useCase.categoryTotals([
        category(spent: 30000, isEssential: true, coinAcronym: "USD"),
      ], userCoinAcronym: "BRL");

      expect(totals.essentialSpent, 0);
    } );
  } );

  group( 'FinancialHealthUseCase limits', () {
    test( 'should use the financial balance as a percentage of the revenue (50% essential)', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 25000);

      // limit = 50% of 1.000,00 = 500,00 -> 250,00 spent = 50%
      expect(useCase.essentialPercentage(totals, user), 50);
    } );

    test( 'should treat any spending without revenue as 100% of the limit', () {
      const totals = CategoryTotals(nonEssentialSpent: 100);

      expect(useCase.nonEssentialPercentage(totals, user), 100);
    } );
  } );

  group( 'FinancialHealthUseCase.calculate', () {
    test( 'should be good when spending is low and the reserve covers the recommended months', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000, nonEssentialSpent: 3000);

      // suggested reserve = 100,00 x 6 months = 600,00
      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: reserve(60000));

      expect(health.name, FinancialHealthUseCase.good);
      expect(health.detailedMessage, isNull);
    } );

    test( 'should count the missing reserve as a deficit in the same direction as spending', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 50000, nonEssentialSpent: 30000);

      // essential 100%, non-essential 100%, reserve deficit 100% -> 100
      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: null);

      expect(health.percentage, 100);
      expect(health.name, FinancialHealthUseCase.badScore);
    } );

    test( 'should be on the right way between 51 and 80', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 40000, nonEssentialSpent: 24000);

      // essential 80%, non-essential 80%, reserve 0% deficit -> 53
      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: reserve(240000));

      expect(health.percentage, 53);
      expect(health.name, FinancialHealthUseCase.rightWay);
    } );

    // With the default 50/30 balance, spending the whole revenue always exceeds a limit first;
    // the "spending more than earning" messages need limits that add up to more than 100%.
    final looseUser = UserEntity(
      id: user.id, photoUrl: "", name: user.name, email: user.email, coinAcronym: "BRL", coinSymbol: "R\$",
      thousandSeparator: ".", decimalSeparator: ",", decimalPlaces: 2, stepMissing: "",
      financialBalance: const UserFinancialBalanceEntity(70, 40, 0),
      settings: user.settings, oldBalance: 0, isRegisterFinished: true,
    );
    const overRevenue = CategoryTotals(revenue: 100000, essentialSpent: 69000, nonEssentialSpent: 39000);

    test( 'should warn about spending more than earning without a reserve before the reserve message', () {
      final health = useCase.calculate(user: looseUser, totals: overRevenue, emergencyReserve: null);

      expect(health.detailedMessage, "expend_more_than_salary_without_reserve");
    } );

    test( 'should warn about spending more than earning when the reserve is enough', () {
      final health = useCase.calculate(user: looseUser, totals: overRevenue, emergencyReserve: reserve(69000 * 6));

      expect(health.detailedMessage, "expend_more_than_salary");
    } );

    test( 'should prioritize limits over the other messages', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 50000);

      expect(useCase.calculate(user: user, totals: totals, emergencyReserve: null).detailedMessage, "over_essential_expenses");
    } );

    test( 'should tell that the reserve is not enough when it is below the suggestion', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000);

      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: reserve(1000));

      expect(health.detailedMessage, "emergency_reserve_not_enough");
    } );

    test( 'should ignore a reserve in another currency instead of comparing different currencies', () {
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000);
      final usdReserve = buildAccount(id: "reserve", amount: 1, coin: usd, typeAccount: AccountEntity.emergencyReserveType);

      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: usdReserve);

      expect(health.detailedMessage, isNull);
    } );
  } );

  group( 'FinancialHealthUseCase with quotations', () {
    final quotes = QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")], updatedAt: quoteTime);

    test( 'should convert the categories in another currency and list the rates used', () {
      // Act
      final totals = useCase.categoryTotals([
        category(spent: 100000, isRevenue: true),
        category(spent: 10000, isEssential: true, coinAcronym: "USD"),
        category(spent: 2000, coinAcronym: "USD"),
        CategoryEntity("no_coin", "name", null, false, false, 0, 500, 0, 2),
      ], userCoinAcronym: "BRL", quotes: quotes);

      // Assert
      // USD 100.00 x 5.25 = R$ 525.00; USD 20.00 x 5.25 = R$ 105.00; a category without currency is in the user's.
      expect(totals.revenue, 100000);
      expect(totals.essentialSpent, 52500);
      expect(totals.nonEssentialSpent, 10500 + 500);
      expect(totals.usedRates, [buildRate("USD", "BRL", "5.25")]);
      expect(totals.isPartial, isFalse);
    } );

    test( 'should leave out and flag as partial a currency without rate', () {
      // Act
      final totals = useCase.categoryTotals([
        category(spent: 10000, isEssential: true, coinAcronym: "USD"),
        category(spent: 10000, isEssential: true, coinAcronym: "EUR"),
      ], userCoinAcronym: "BRL", quotes: quotes);

      // Assert
      expect(totals.essentialSpent, 52500);
      expect(totals.usedRates.map((rate) => rate.pair), ["USD-BRL"]);
      expect(totals.isPartial, isTrue);
    } );

    test( 'should not list any rate when everything is in the user currency', () {
      // Act
      final totals = useCase.categoryTotals([category(spent: 100, isRevenue: true)], userCoinAcronym: "BRL", quotes: quotes);

      // Assert
      expect(totals.usedRates, isEmpty);
      expect(totals.isPartial, isFalse);
    } );

    test( 'should be partial without quotations when another currency exists', () {
      // Act
      final totals = useCase.categoryTotals([category(spent: 100, coinAcronym: "USD")], userCoinAcronym: "BRL");

      // Assert
      expect(totals.isPartial, isTrue);
      expect(totals.nonEssentialSpent, 0);
    } );

    test( 'should compare a reserve in another currency converted by the rate', () {
      // Arrange
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000);
      // Suggested = R$ 600,00; USD 100.00 x 5.25 = R$ 525,00 -> not enough.
      final usdReserve = buildAccount(id: "reserve", amount: 10000, coin: usd, typeAccount: AccountEntity.emergencyReserveType);

      // Act
      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: usdReserve, quotes: quotes);

      // Assert
      expect(health.detailedMessage, "emergency_reserve_not_enough");
    } );

    test( 'should consider a converted reserve enough when it covers the suggestion', () {
      // Arrange
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000);
      // USD 200.00 x 5.25 = R$ 1.050,00 >= R$ 600,00.
      final usdReserve = buildAccount(id: "reserve", amount: 20000, coin: usd, typeAccount: AccountEntity.emergencyReserveType);

      // Act
      final health = useCase.calculate(user: user, totals: totals, emergencyReserve: usdReserve, quotes: quotes);

      // Assert
      expect(health.detailedMessage, isNull);
      expect(health.name, FinancialHealthUseCase.good);
    } );

    test( 'should not compare a reserve in a currency without rate', () {
      // Arrange
      const totals = CategoryTotals(revenue: 100000, essentialSpent: 10000);
      final eurReserve = buildAccount(id: "reserve", amount: 1, coin: const CoinEntity(name: "coins.EUR", acronym: "EUR", symbol: "€", thousandSeparator: ".", decimalSeparator: ",", decimalPlaces: 2), typeAccount: AccountEntity.emergencyReserveType);

      // Act
      final withRate = useCase.calculate(user: user, totals: totals, emergencyReserve: eurReserve, quotes: quotes);
      final without = useCase.calculate(user: user, totals: totals, emergencyReserve: null, quotes: quotes);

      // Assert
      // Not comparable: no reserve message and no reserve indicator (unlike having no reserve).
      expect(withRate.detailedMessage, isNull);
      expect(without.detailedMessage, "no_emergency_reserve");
    } );
  } );

  test( 'should be creatable at runtime (DI builds it with a non-const call)', () {
    // Tear-off: a const constructor call is not counted as executed by the coverage.
    const create = FinancialHealthUseCase.new;
    expect( create(), isA<FinancialHealthUseCase>() );
  } );
}
