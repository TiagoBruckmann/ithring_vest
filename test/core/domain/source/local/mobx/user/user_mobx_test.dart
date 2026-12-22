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
  late MockGoalMobx goalMobx;
  late MockFinancialHealthMobx healthMobx;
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
    registerFallbackValue(buildUser());
  } );

  UserMobx buildStore() {
    final userMobx = UserMobx(accountMobx, categoryMobx, cardMobx, releaseMobx, quoteMobx, paymentMethodMobx, goalMobx, healthMobx, authUseCase);
    runInAction(() => userMobx.user = buildUser());
    return userMobx;
  }

  setUp( () {
    Session.user = buildUser();
    accountUseCase = MockAccountUseCase();
    categoryUseCase = MockCategoryUseCase();
    when(() => categoryUseCase.currentMonthKey).thenReturn("2026-11");
    authUseCase = MockAuthUseCase();
    cardMobx = MockCardMobx();
    when(() => cardMobx.getCards(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
    paymentMethodMobx = MockPaymentMethodMobx();
    goalMobx = MockGoalMobx();
    when(() => goalMobx.getGoals(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
    healthMobx = MockFinancialHealthMobx();
    when(() => healthMobx.load(user: any(named: "user"), forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
    releaseUseCase = MockReleaseUseCase();
    releaseMobx = ReleaseMobx(releaseUseCase);
    when(releaseUseCase.getLastReleases).thenAnswer((_) async => right(<ReleaseEntity>[buildRelease()]));
    quoteMobx = buildQuoteMobx();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
    categoryMobx = CategoryMobx(categoryUseCase, healthUseCase, quoteMobx);
    store = buildStore();
  } );

  void stubData({ required List<CategoryEntity> categories, required List<AccountEntity> accounts }) {
    when(() => categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories));
    when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
  }

  group( 'UserMobx.logout', () {
    test( 'should clear every store and the session user after signing out', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount()]);
      when(() => authUseCase.logout()).thenAnswer((_) async => right(null));
      await store.loadUserData();

      // Act
      await store.logout();

      // Assert
      expect(store.result, isA<StoreSuccess>());
      expect(accountMobx.accountList, isEmpty);
      expect(categoryMobx.isLoaded, isFalse);
      expect(releaseMobx.lastReleases, isEmpty);
      expect(releaseMobx.isLoaded, isFalse);
      expect(Session.user.id, isEmpty);
      expect(store.user, UserEntity.empty());
      verify(() => cardMobx.reset()).called(1);
      verify(() => paymentMethodMobx.reset()).called(1);
      verify(() => goalMobx.reset()).called(1);
      verify(() => healthMobx.reset()).called(1);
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
      verifyNever(() => goalMobx.reset());
      verifyNever(() => healthMobx.reset());
    } );
  } );

  group( 'UserMobx.deleteAccount', () {
    test( 'should clear every store and the session user after deleting the account', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount()]);
      when(() => authUseCase.deleteAccount(any())).thenAnswer((_) async => right(null));
      await store.loadUserData();

      // Act
      await store.deleteAccount("secret123");

      // Assert
      expect(( store.result as StoreSuccess ).message, "toast.success.user_account_deleted");
      expect(accountMobx.accountList, isEmpty);
      expect(Session.user.id, isEmpty);
      expect(store.user, UserEntity.empty());
      verify(() => authUseCase.deleteAccount("secret123")).called(1);
      verify(() => healthMobx.reset()).called(1);
    } );

    test( 'should keep the user data when the deletion fails', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount()]);
      when(() => authUseCase.deleteAccount(any())).thenAnswer((_) async => left(UserPwdNotFoundFailure("validations.invalid.current_password")));
      await store.loadUserData();

      // Act
      await store.deleteAccount("wrong");

      // Assert
      expect(( store.result as StoreFailure ).message, "validations.invalid.current_password");
      expect(accountMobx.accountList, hasLength(1));
      expect(Session.user.id, "uid");
      verifyNever(() => healthMobx.reset());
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
    test( 'should load accounts, categories, releases, cards, goals and then the financial health', () async {
      // Arrange
      stubData(categories: [], accounts: []);

      // Act
      await store.loadUserData();

      // Assert
      expect(accountMobx.isLoaded, isTrue);
      expect(categoryMobx.isLoaded, isTrue);
      expect(releaseMobx.lastReleases, hasLength(1));
      verify(() => cardMobx.getCards()).called(1);
      verify(() => goalMobx.getGoals()).called(1);
      verify(() => healthMobx.load(user: buildUser())).called(1);
    } );

    test( 'should reload everything (and the financial health) when forced', () async {
      // Arrange
      stubData(categories: [], accounts: []);
      await store.loadUserData();

      // Act
      await store.loadUserData(forceRefresh: true);

      // Assert
      verify(() => accountUseCase.getUserAccounts()).called(2);
      verify(() => categoryUseCase.getUserCategories()).called(2);
      verify(() => releaseUseCase.getLastReleases()).called(2);
      verify(() => cardMobx.getCards(forceRefresh: true)).called(1);
      verify(() => goalMobx.getGoals(forceRefresh: true)).called(1);
      verify(() => healthMobx.load(user: buildUser(), forceRefresh: true)).called(1);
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
      store = buildStore();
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

    test( 'should load the financial health only after the quotations', () async {
      // Arrange
      stubData(categories: [], accounts: [buildAccount(id: "usd", coin: usd)]);
      DateTime? quotedAtHealthLoad;
      when(() => healthMobx.load(user: any(named: "user"), forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {
        quotedAtHealthLoad = quoteMobx.updatedAt;
      });

      // Act
      await store.loadUserData();

      // Assert
      expect(quotedAtHealthLoad, quoteNow.toUtc());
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
