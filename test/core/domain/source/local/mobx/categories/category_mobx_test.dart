import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixed_clock.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

void main() {
  late MockCategoryUseCase categoryUseCase;
  late CategoryMobx store;

  setUp( () {
    Session.user = buildUser();
    categoryUseCase = MockCategoryUseCase();
    when(() => categoryUseCase.currentMonthKey).thenReturn("2026-11");
    store = CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), buildQuoteMobx());
  } );

  group( 'CategoryMobx.getCategories', () {
    test( 'should load once and expose the totals in the user currency only', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([
        buildCategory(id: "salary", isRevenue: true, isEssentialExpense: false, valueSpent: 500000),
        buildCategory(id: "house", valueSpent: 100000),
        buildCategory(id: "fun", isEssentialExpense: false, valueSpent: 20000),
        buildCategory(id: "trip", isEssentialExpense: false, valueSpent: 99999, coin: usd),
      ]));

      // Act
      await store.getCategories();
      await store.getCategories();

      // Assert
      verify(() => categoryUseCase.getUserCategories()).called(1);
      expect(store.isLoaded, isTrue);
      expect(store.categoriesList, hasLength(4));
      expect(store.revenueAmount, 500000);
      expect(store.expenseAmount, 120000);
      expect(store.loadedMonthKey, "2026-11");
    } );

    test( 'should keep the month read before loading, even when the month turns during the load', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async {
        when(() => categoryUseCase.currentMonthKey).thenReturn("2026-12");
        return right([buildCategory()]);
      });

      // Act
      await store.getCategories();

      // Assert
      expect(store.loadedMonthKey, "2026-11");
    } );

    test( 'should reload when forced', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([buildCategory()]));
      await store.getCategories();

      // Act
      await store.getCategories(forceRefresh: true);

      // Assert
      verify(() => categoryUseCase.getUserCategories()).called(2);
      expect(store.categoriesList, hasLength(1));
    } );

    test( 'should expose the load failure without touching the list', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.getCategories();

      // Assert
      expect(( store.loadResult as StoreFailure ).message, "toast.error.server");
      expect(store.isLoaded, isFalse);
      expect(store.categoriesList, isEmpty);
      expect(store.revenueAmount, 0);
      expect(store.loadedMonthKey, "");
    } );
  } );

  group( 'CategoryMobx retry', () {
    test( 'should clear the previous failure when loading again', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.getCategories();
      StoreResult? resultWhileLoading = const StoreSuccess("");
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async {
        resultWhileLoading = store.loadResult;
        return right([buildCategory()]);
      });

      // Act
      await store.getCategories(forceRefresh: true);

      // Assert
      expect(resultWhileLoading, isNull);
      expect(store.loadResult, isNull);
      expect(store.isLoaded, isTrue);
    } );
  } );

  group( 'CategoryMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.getCategories();
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([buildCategory()]));
      await store.getCategories();

      // Act
      store.reset();

      // Assert
      expect(store.categoriesList, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.loadResult, isNull);
      expect(store.loadedMonthKey, "");
    } );
  } );

  group( 'CategoryMobx totals with quotations', () {
    test( 'should convert the categories in another currency when the quotation arrives', () async {
      // Arrange
      final quoteRepo = MockQuoteRepo();
      stubQuotes(quoteRepo, rates: [buildRate("USD", "BRL", "5")]);
      final quoteMobx = buildQuoteMobx(repo: quoteRepo, clock: FixedClock(DateTime(2026, 11, 19, 12, 30)));
      store = CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), quoteMobx);
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([
        buildCategory(id: "salary", isRevenue: true, valueSpent: 500000),
        buildCategory(id: "trip", isEssentialExpense: false, coin: usd),
      ]));
      await store.getCategories();
      expect(store.totals.isPartial, isTrue);

      // Act
      await quoteMobx.loadQuotes(accounts: const [], categories: store.categoriesList, userCoinAcronym: "BRL");

      // Assert
      // USD 100.00 x 5 = R$ 500,00.
      expect(store.expenseAmount, 50000);
      expect(store.revenueAmount, 500000);
      expect(store.totals.isPartial, isFalse);
      expect(store.totals.usedRates.single.pair, "USD-BRL");
    } );
  } );

  group( 'CategoryMobx load in progress', () {
    test( 'should await the refresh in progress instead of returning the old categories', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([buildCategory()]));
      await store.getCategories();
      final completer = Completer<Either<Failure, List<CategoryEntity>>>();
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) => completer.future);
      final refresh = store.getCategories(forceRefresh: true);

      // Act
      var isDone = false;
      final read = store.getCategories().then((_) => isDone = true);
      await pumpEventQueue();

      // Assert
      expect(isDone, isFalse);
      completer.complete(right([buildCategory(), buildCategory(id: "fun")]));
      await Future.wait([refresh, read]);
      expect(isDone, isTrue);
      expect(store.categoriesList, hasLength(2));
      verify(() => categoryUseCase.getUserCategories()).called(2);
    } );

    test( 'should forget the load in progress on reset', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<CategoryEntity>>>();
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) => completer.future);
      final pending = store.getCategories();

      // Act
      store.reset();
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([buildCategory()]));
      await store.getCategories();

      // Assert
      verify(() => categoryUseCase.getUserCategories()).called(2);
      completer.complete(right(<CategoryEntity>[]));
      await pending;
    } );
  } );

  group( 'CategoryMobx.isCurrentMonth', () {
    test( 'should be false before loading', () {
      expect(store.isCurrentMonth, isFalse);
    } );

    test( 'should be true for the categories of the current month and false after it turns', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right([buildCategory()]));
      await store.getCategories();

      // Act / Assert
      expect(store.isCurrentMonth, isTrue);
      when(() => categoryUseCase.currentMonthKey).thenReturn("2026-12");
      expect(store.isCurrentMonth, isFalse);
    } );
  } );
}
