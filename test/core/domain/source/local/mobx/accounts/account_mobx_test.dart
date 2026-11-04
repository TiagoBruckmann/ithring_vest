import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';

void main() {
  late MockAccountUseCase accountUseCase;
  late MockTypeAccountUseCase typeAccountUseCase;
  late MockCoinUseCase coinUseCase;
  late AccountMobx store;

  const aggregator = AccountAggregator();

  setUpAll( () {
    registerFallbackValue(buildAccount());
    registerFallbackValue(buildUser());
  } );

  setUp( () {
    Session.user = buildUser();
    accountUseCase = MockAccountUseCase();
    typeAccountUseCase = MockTypeAccountUseCase();
    coinUseCase = MockCoinUseCase();
    store = AccountMobx(accountUseCase, typeAccountUseCase, coinUseCase, aggregator);
  } );

  List<AccountEntity> hierarchy() => aggregator.buildHierarchy([
    buildAccount(id: "main", amount: 10000, isDefault: true),
    buildAccount(id: "reserve", father: "main", amount: 5000, typeAccount: AccountEntity.emergencyReserveType),
    buildAccount(id: "usd", amount: 2000, coin: usd),
  ]);

  group( 'AccountMobx.getAccounts', () {
    test( 'should load once and expose patrimony per currency, default account and reserve', () async {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));

      await store.getAccounts();
      await store.getAccounts();

      verify(() => accountUseCase.getUserAccounts()).called(1);
      expect(store.isLoaded, isTrue);
      expect(store.patrimony.map((item) => item.coinAcronym), ["BRL", "USD"]);
      expect(store.patrimony.first.amount, 15000);
      expect(store.defaultAccount?.id, "main");
      expect(store.emergencyReserveAccount?.id, "reserve");
    } );

    test( 'should reload when forced', () async {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));

      await store.getAccounts();
      await store.getAccounts(forceRefresh: true);

      verify(() => accountUseCase.getUserAccounts()).called(2);
      expect(store.accountList, hasLength(2));
    } );

    test( 'should expose the load failure without touching the list', () async {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      await store.getAccounts();

      expect(store.loadResult, isA<StoreFailure>());
      expect(store.isLoaded, isFalse);
      expect(store.accountList, isEmpty);
    } );
  } );

  group( 'AccountMobx.fatherOptions', () {
    test( 'should only offer independent accounts and never the account being edited', () async {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();

      store.account = buildAccount(id: "usd");

      expect(store.fatherOptions.map((account) => account.id), ["main"]);
    } );
  } );

  group( 'AccountMobx.deleteAccount', () {
    test( 'should expose the business rule failure', () async {
      when(() => accountUseCase.deleteUserAccount(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.account_with_balance")));

      await store.deleteAccount(buildAccount(amount: 100));

      expect(( store.result as StoreFailure ).message, "toast.error.account_with_balance");
      expect(store.isLoading, isFalse);
    } );

    test( 'should reload the accounts after deleting', () async {
      when(() => accountUseCase.deleteUserAccount(any())).thenAnswer((_) async => right(null));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));

      await store.deleteAccount(buildAccount());

      expect(store.result, isA<StoreSuccess>());
      verify(() => accountUseCase.getUserAccounts()).called(1);
    } );
  } );

  group( 'AccountMobx.validateAndRegisterAccount', () {
    test( 'should require an account type before creating', () async {
      await store.validateAndRegisterAccount(false);

      expect(( store.result as StoreFailure ).message, "validations.required.type_account");
      verifyNever(() => accountUseCase.createUserAccount(any(), user: any(named: "user")));
    } );

    test( 'should update with the value parsed in the account currency', () async {
      when(() => accountUseCase.updateUserAccount(any())).thenAnswer((_) async => right(null));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      store.account = buildAccount(id: "usd", coin: usd);
      store.isUpdating = true;
      store.setDefaultCoin(usd);
      store.amountController.updateValue(1000.5);

      await store.validateAndRegisterAccount(false);

      final updated = verify(() => accountUseCase.updateUserAccount(captureAny())).captured.single as AccountEntity;
      expect(updated.amountInCents, 100050);
      expect(store.result, isA<StoreSuccess>());
    } );
  } );

  group( 'AccountMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();

      store.reset();

      expect(store.accountList, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.result, isNull);
    } );
  } );
}
