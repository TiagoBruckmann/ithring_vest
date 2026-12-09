import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/firebase_platform_mocks.dart';
import '../../../../../../helpers/fixed_clock.dart';
import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

void main() {
  late MockAccountUseCase accountUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockAuthUseCase authUseCase;
  late MockCardMobx cardMobx;
  late MockPaymentMethodMobx paymentMethodMobx;
  late MockReleaseUseCase releaseUseCase;
  late ReleaseMobx releaseMobx;
  late AccountMobx accountMobx;
  late CategoryMobx categoryMobx;
  late QuoteMobx quoteMobx;
  late UserMobx store;

  const aggregator = AccountAggregator();
  const healthUseCase = FinancialHealthUseCase();

  setUpAll( () async {
    // UserMobx.setUser calls Session.crash (FirebaseCrashlytics.instance).
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    Session.user = buildUser();
    accountUseCase = MockAccountUseCase();
    categoryUseCase = MockCategoryUseCase();
    when(() => categoryUseCase.currentMonthKey).thenReturn("2026-11");
    authUseCase = MockAuthUseCase();
    cardMobx = MockCardMobx();
    paymentMethodMobx = MockPaymentMethodMobx();
    releaseUseCase = MockReleaseUseCase();
    releaseMobx = ReleaseMobx(releaseUseCase);
    when(releaseUseCase.getLastReleases).thenAnswer((_) async => right(<ReleaseEntity>[buildRelease()]));
    quoteMobx = buildQuoteMobx();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
    categoryMobx = CategoryMobx(categoryUseCase, healthUseCase, quoteMobx);
    store = UserMobx(accountMobx, categoryMobx, cardMobx, releaseMobx, quoteMobx, paymentMethodMobx, healthUseCase, authUseCase);
    runInAction(() => store.user = buildUser());
  } );

  void stubData({ required List<CategoryEntity> categories, required List<AccountEntity> accounts }) {
    when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories));
    when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
  }

  group( 'UserMobx.financialHealth', () {
    test( 'should only be ready after accounts and categories are loaded', () async {
      stubData(categories: [], accounts: []);

      expect(store.isFinancialHealthReady, isFalse);
      await store.loadUserData();
      expect(store.isFinancialHealthReady, isTrue);
    } );

    test( 'should be recalculated from the loaded data (never persisted)', () async {
      stubData(
        categories: [
          const CategoryEntity("salary", "salary", null, true, false, 0, 100000, 0, 2),
          const CategoryEntity("house", "house", null, false, true, 0, 50000, 0, 2),
        ],
        accounts: [],
      );

      await store.loadUserData();

      expect(store.financialHealth.detailedMessage, "over_essential_expenses");
      expect(categoryMobx.revenueAmount, 100000);
      expect(categoryMobx.expenseAmount, 50000);
    } );

    test( 'should use the emergency reserve account found by type', () async {
      stubData(
        categories: [
          const CategoryEntity("salary", "salary", null, true, false, 0, 100000, 0, 2),
          const CategoryEntity("house", "house", null, false, true, 0, 10000, 0, 2),
        ],
        accounts: [buildAccount(id: "reserve", amount: 60000, typeAccount: AccountEntity.emergencyReserveType)],
      );

      await store.loadUserData();

      expect(store.financialHealth.name, FinancialHealthUseCase.good);
      expect(store.financialHealth.detailedMessage, isNull);
    } );
  } );

  group( 'UserMobx.logout', () {
    test( 'should clear every store and the session user after signing out', () async {
      stubData(categories: [], accounts: [buildAccount()]);
      when(() => authUseCase.logout()).thenAnswer((_) async => right(null));
      await store.loadUserData();

      await store.logout();

      expect(store.result, isA<StoreSuccess>());
      expect(accountMobx.accountList, isEmpty);
      expect(categoryMobx.isLoaded, isFalse);
      expect(releaseMobx.lastReleases, isEmpty);
      expect(releaseMobx.isLoaded, isFalse);
      expect(Session.user.id, isEmpty);
      expect(store.user, UserEntity.empty());
      verify(() => cardMobx.reset()).called(1);
      verify(() => paymentMethodMobx.reset()).called(1);
    } );

    test( 'should keep the user data when signing out fails', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount()]);
      when(() => authUseCase.logout()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.loadUserData();

      // Act
      await store.logout();

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.server");
      expect(accountMobx.accountList, hasLength(1));
      expect(Session.user.id, "uid");
      expect(releaseMobx.lastReleases, hasLength(1));
      verifyNever(() => cardMobx.reset());
      verifyNever(() => paymentMethodMobx.reset());
    } );
  } );

  group( 'UserMobx.setUser', () {
    test( 'should update the store and the session user and set a greeting', () {
      // Arrange
      Session.user = UserEntity.empty();
      final user = buildUser(id: "new_uid");

      // Act
      store.setUser(user);

      // Assert
      expect(store.user, user);
      expect(Session.user, user);
      // The greeting depends on the real clock (DateTime.now in production code).
      expect(store.greeting, isIn(["morning", "afternoon", "evening"]));
    } );

    test( 'should advance the register step locally and in the session', () {
      // Arrange
      store.setUser(buildUser(stepMissing: StepMissingEnum.accounts.name, isRegisterFinished: false));

      // Act
      store.advanceRegisterStep();

      // Assert
      expect(store.user.stepMissing, StepMissingEnum.creditCard.name);
      expect(Session.user.stepMissing, StepMissingEnum.creditCard.name);
      expect(store.user.isRegisterFinished, isFalse);
    } );

    test( 'should finish the register when advancing from the credit card step', () {
      // Arrange
      store.setUser(buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false));

      // Act
      store.advanceRegisterStep();

      // Assert
      expect(store.user.stepMissing, isEmpty);
      expect(store.user.isRegisterFinished, isTrue);
    } );
  } );

  group( 'UserMobx.loadUserData', () {
    test( 'should reload accounts, categories and the last releases when forced', () async {
      // Arrange
      stubData(categories: [], accounts: []);
      await store.loadUserData();

      // Act
      await store.loadUserData(forceRefresh: true);

      // Assert
      verify(() => accountUseCase.getUserAccounts()).called(2);
      verify(() => categoryUseCase.getUserCategories()).called(2);
      verify(() => releaseUseCase.getLastReleases()).called(2);
    } );
  } );

  group( 'UserMobx quotations', () {
    late MockQuoteRepo quoteRepo;
    final quoteNow = DateTime(2026, 11, 19, 12, 30);

    setUp( () {
      quoteRepo = MockQuoteRepo();
      quoteMobx = buildQuoteMobx(repo: quoteRepo, clock: FixedClock(quoteNow));
      accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
      categoryMobx = CategoryMobx(categoryUseCase, healthUseCase, quoteMobx);
      store = UserMobx(accountMobx, categoryMobx, cardMobx, releaseMobx, quoteMobx, paymentMethodMobx, healthUseCase, authUseCase);
      runInAction(() => store.user = buildUser());
      stubQuotes(quoteRepo, rates: [buildRate("USD", "BRL", "5")]);
    } );

    test( 'should load the quotations needed by the accounts and categories after the data', () async {
      // Arrange
      stubData(
        categories: [const CategoryEntity("trip", "trip", null, false, false, 0, 100, 0, 2, coinAcronym: "EUR", coinSymbol: "€")],
        accounts: [buildAccount(), buildAccount(id: "usd", coin: usd)],
      );

      // Act
      await store.loadUserData();

      // Assert
      final pairs = verify(() => quoteRepo.getLastRates(captureAny())).captured.single as List<String>;
      expect(pairs, unorderedEquals(["USD-BRL", "EUR-BRL"]));
      expect(quoteMobx.updatedAt, quoteNow.toUtc());
      // The patrimony is rebuilt with the quotation.
      expect(accountMobx.patrimony.single.coinAcronym, "BRL");
    } );

    test( 'should not fetch the quotations again inside the TTL, but retry a failure when forced', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount(id: "usd", coin: usd)]);
      stubQuotes(quoteRepo, failure: ServerFailure("toast.error.quote_unavailable"));
      await store.loadUserData();

      // Act
      await store.loadUserData();
      await store.loadUserData(forceRefresh: true);

      // Assert
      verify(() => quoteRepo.getLastRates(any())).called(2);
      expect(quoteMobx.hasFailed, isTrue);
    } );

    test( 'should not fetch quotations when everything is in the user currency', () async {
      // Arrange
      stubData(categories: [const CategoryEntity("salary", "salary", null, true, false, 0, 100000, 0, 2)], accounts: [buildAccount()]);

      // Act
      await store.loadUserData(forceRefresh: true);

      // Assert
      verifyZeroInteractions(quoteRepo);
    } );

    test( 'should compare a reserve in another currency through the quotation', () async {
      // Arrange
      stubData(
        categories: [
          const CategoryEntity("salary", "salary", null, true, false, 0, 100000, 0, 2),
          const CategoryEntity("house", "house", null, false, true, 0, 10000, 0, 2),
        ],
        // Suggested reserve = R$ 600,00; USD 10.00 x 5 = R$ 50,00.
        accounts: [buildAccount(id: "reserve", amount: 1000, coin: usd, typeAccount: AccountEntity.emergencyReserveType)],
      );

      // Act
      await store.loadUserData();

      // Assert
      expect(store.financialHealth.detailedMessage, "emergency_reserve_not_enough");
    } );

    test( 'should ignore a reserve in another currency without quotation', () async {
      // Arrange
      stubQuotes(quoteRepo, failure: UnauthorizedFailure("toast.error.quote_unavailable"));
      stubData(
        categories: [
          const CategoryEntity("salary", "salary", null, true, false, 0, 100000, 0, 2),
          const CategoryEntity("house", "house", null, false, true, 0, 10000, 0, 2),
        ],
        accounts: [buildAccount(id: "reserve", amount: 1000, coin: usd, typeAccount: AccountEntity.emergencyReserveType)],
      );

      // Act
      await store.loadUserData();

      // Assert
      expect(store.financialHealth.detailedMessage, isNull);
    } );

    test( 'should clear the quotations on logout', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount(id: "usd", coin: usd)]);
      when(() => authUseCase.logout()).thenAnswer((_) async => right(null));
      await store.loadUserData();
      expect(quoteMobx.snapshot.isEmpty, isFalse);

      // Act
      await store.logout();

      // Assert
      expect(quoteMobx.snapshot.isEmpty, isTrue);
      expect(quoteMobx.updatedAt, isNull);
    } );
  } );

  group( 'UserMobx.greetingForHour', () {
    test( 'should return morning from 5 to 11', () {
      expect( UserMobx.greetingForHour( 5 ), 'morning' );
      expect( UserMobx.greetingForHour( 11 ), 'morning' );
    } );

    test( 'should return afternoon from 12 to 17', () {
      expect( UserMobx.greetingForHour( 12 ), 'afternoon' );
      expect( UserMobx.greetingForHour( 17 ), 'afternoon' );
    } );

    test( 'should return evening from 18 to 4', () {
      expect( UserMobx.greetingForHour( 18 ), 'evening' );
      expect( UserMobx.greetingForHour( 23 ), 'evening' );
      expect( UserMobx.greetingForHour( 0 ), 'evening' );
      expect( UserMobx.greetingForHour( 4 ), 'evening' );
    } );
  } );
}
