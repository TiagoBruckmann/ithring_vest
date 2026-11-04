import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';

void main() {
  late MockAccountUseCase accountUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockAuthUseCase authUseCase;
  late MockCardMobx cardMobx;
  late AccountMobx accountMobx;
  late CategoryMobx categoryMobx;
  late UserMobx store;

  const aggregator = AccountAggregator();
  const healthUseCase = FinancialHealthUseCase();

  setUp( () {
    Session.user = buildUser();
    accountUseCase = MockAccountUseCase();
    categoryUseCase = MockCategoryUseCase();
    authUseCase = MockAuthUseCase();
    cardMobx = MockCardMobx();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator);
    categoryMobx = CategoryMobx(categoryUseCase, healthUseCase);
    store = UserMobx(accountMobx, categoryMobx, cardMobx, healthUseCase, authUseCase);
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
      expect(Session.user.id, isEmpty);
      expect(store.user, UserEntity.empty());
      verify(() => cardMobx.reset()).called(1);
    } );
  } );
}
