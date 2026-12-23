import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixed_clock.dart';
import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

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
    store = AccountMobx(accountUseCase, typeAccountUseCase, coinUseCase, aggregator, buildQuoteMobx());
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
      when(() => accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => right(null));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      store.account = buildAccount(id: "usd", coin: usd);
      store.isUpdating = true;
      store.setDefaultCoin(usd);
      store.amountController.updateValue(1000.5);

      await store.validateAndRegisterAccount(false);

      final updated = verify(() => accountUseCase.updateUserAccount(captureAny(), original: any(named: "original"))).captured.single as AccountEntity;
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

    test( 'should restore BRL as the form currency when there is no signed user', () {
      // Arrange
      Session.user = UserEntity.empty();
      store.setDefaultCoin(usd);

      // Act
      store.reset();

      // Assert
      expect(store.defaultCoin, brl);
    } );

    test( 'should restore the user currency as the form currency', () {
      // Arrange
      store.setDefaultCoin(usd);

      // Act
      store.clearFields();

      // Assert
      expect(store.defaultCoin.acronym, "BRL");
      expect(store.defaultCoin.symbol, "R\$");
      expect(store.defaultCoin.decimalPlaces, 2);
    } );
  } );

  group( 'AccountMobx.setAccountData', () {
    test( 'should rebuild the amount mask with the user currency when the store was created before the user (regression x100)', () async {
      // Arrange: the store is created at the splash, before Session.user exists
      Session.user = UserEntity.empty();
      final splashStore = AccountMobx(accountUseCase, typeAccountUseCase, coinUseCase, aggregator, buildQuoteMobx());
      Session.user = buildUser();
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([buildTypeAccount()]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));

      // Act: open the create form and type 25000 (R$ 250,00)
      await splashStore.setAccountData();
      splashStore.amountController.text = "25000";

      // Assert
      expect(splashStore.defaultCoin.acronym, brl.acronym);
      expect(splashStore.amountController.text, startsWith(brl.symbol));
      final cents = Session.coinFormatter.maskToInt(
        splashStore.amountController.text,
        thousandSeparator: brl.thousandSeparator,
        decimalSeparator: brl.decimalSeparator,
      );
      expect(cents, 25000);
    } );

    test( 'should load coins and register type accounts without loading the accounts in the register', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getUserRegisterTypeAccounts()).thenAnswer((_) async => right([buildTypeAccount()]));

      // Act
      await store.setAccountData(isRegisterUser: true);

      // Assert
      expect(store.coins, [brl, usd]);
      expect(store.typeAccountList, [buildTypeAccount()]);
      expect(store.isUpdating, isFalse);
      verifyNever(() => typeAccountUseCase.getAllTypeAccounts());
      verifyNever(() => accountUseCase.getUserAccounts());
    } );

    test( 'should not reload the coins once they are loaded', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getUserRegisterTypeAccounts()).thenAnswer((_) async => right([]));
      await store.setAccountData(isRegisterUser: true);

      // Act
      await store.setAccountData(isRegisterUser: true);

      // Assert
      verify(() => coinUseCase.getCoins()).called(1);
    } );

    test( 'should fall back to BRL and expose the failures when coins and types fail', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => left(ServerFailure("toast.error.coins")));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.types")));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));

      // Act
      await store.setAccountData();

      // Assert
      expect(store.coins, [brl]);
      expect(store.typeAccountList, isEmpty);
      expect(store.result, isA<StoreFailure>());
    } );

    test( 'should fill the form with the account to update, found by ISO code', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([buildTypeAccount()]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      final account = buildAccount(id: "savings", father: "main", amount: 100050, coin: usd).copyWith(qtdStock: 3, isBlocked: true);

      // Act
      await store.setAccountData(accountToUpd: account);

      // Assert
      expect(store.account, account);
      expect(store.fatherAccount.id, "main");
      expect(store.nameController.text, "name_savings");
      expect(store.defaultCoin, usd);
      expect(store.amountController.text, "\$ 1,000.50");
      expect(store.qtdStockController.numberValue, 3);
      expect(store.isBlocked, isTrue);
      expect(store.isUpdating, isTrue);
      verify(() => accountUseCase.getUserAccounts()).called(1);
    } );

    test( 'should build the currency from the account when it is not in the coins list', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));

      // Act
      await store.setAccountData(accountToUpd: buildAccount(id: "yen", amount: 100000, coin: jpy));

      // Assert
      expect(store.defaultCoin, jpy);
      expect(store.fatherAccount, const AccountEntity.empty());
      expect(store.amountController.text, "¥ 1,000");
    } );

    test( 'should build an empty currency when the account has no currency fields', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      final legacy = AccountEntity(id: "legacy", name: "Legacy", typeAccount: "", amount: "0", oldBalance: "0", isDefault: false, isBlocked: false, isInvestmentAccount: false, qtdStock: 0, hasRate: false, hasQtdStock: false);

      // Act
      await store.setAccountData(accountToUpd: legacy);

      // Assert
      expect(store.defaultCoin.acronym, isEmpty);
      expect(store.defaultCoin.name, "coins.");
      expect(store.defaultCoin.symbol, isEmpty);
    } );
  } );

  group( 'AccountMobx.setFatherAccount', () {
    test( 'should use the informed account', () {
      // Arrange
      final father = buildAccount(id: "father");

      // Act
      store.setFatherAccount("", account: father);

      // Assert
      expect(store.fatherAccount, father);
    } );

    test( 'should make the account independent when the id is not found', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();
      store.setFatherAccount("main");

      // Act
      store.setFatherAccount("");

      // Assert
      expect(store.fatherAccount, const AccountEntity.empty());
    } );
  } );

  group( 'AccountMobx.toggleTypeAccountSelection', () {
    setUp( () {
      runInAction(() => store.typeAccountList.addAll([
        buildTypeAccount(),
        buildTypeAccount(id: "stocks", isInvestmentAccount: true),
      ]));
    } );

    test( 'should keep a single selected type and follow its investment flag', () {
      // Act
      store.toggleTypeAccountSelection(store.typeAccountList.first);
      store.toggleTypeAccountSelection(store.typeAccountList.last);

      // Assert
      expect(store.typeAccountList.map((type) => type.isSelected), [false, true]);
      expect(store.account.isInvestmentAccount, isTrue);
    } );

    test( 'should ignore a type that is not in the list but still deselect the previous one', () {
      // Arrange
      store.toggleTypeAccountSelection(store.typeAccountList.first);

      // Act
      store.toggleTypeAccountSelection(buildTypeAccount(id: "unknown"));

      // Assert
      expect(store.typeAccountList.where((type) => type.isSelected), isEmpty);
      expect(store.typeAccountList, hasLength(2));
      expect(store.account.isInvestmentAccount, isFalse);
    } );

    test( 'should deselect the type when the fields are cleared', () {
      // Arrange
      store.toggleTypeAccountSelection(store.typeAccountList.last);

      // Act
      store.clearFields();

      // Assert
      expect(store.typeAccountList.where((type) => type.isSelected), isEmpty);
    } );
  } );

  group( 'AccountMobx.validateAndRegisterAccount create', () {
    setUp( () {
      runInAction(() => store.typeAccountList.add(buildTypeAccount(isSelected: true)));
    } );

    test( 'should create the default account in the register with the form currency', () async {
      // Arrange
      when(() => accountUseCase.createUserAccount(any(), user: any(named: "user"))).thenAnswer((_) async => right(buildAccount()));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      store.nameController.text = "  Bank  ";
      store.setDefaultCoin(usd);
      store.amountController.updateValue(1000.5);
      store.qtdStockController.updateValue(2);
      store.setFatherAccount("", account: buildAccount(id: "main"));

      // Act
      await store.validateAndRegisterAccount(true);

      // Assert
      final created = verify(() => accountUseCase.createUserAccount(captureAny(), user: Session.user)).captured.single as AccountEntity;
      expect(created.name, "Bank");
      expect(created.isDefault, isTrue);
      expect(created.father, "main");
      expect(created.coinAcronym, "USD");
      expect(created.amountInCents, 100050);
      expect(created.qtdStock, 2);
      expect(created.typeAccount, "default_type_account.checking_account");
      expect(( store.result as StoreSuccess ).message, "toast.success.account_created_register_user");
      expect(store.accountList, hasLength(2));
      expect(store.nameController.text, isEmpty);
      expect(store.isLoading, isFalse);
    } );

    test( 'should create a non default account outside the register', () async {
      // Arrange
      when(() => accountUseCase.createUserAccount(any(), user: any(named: "user"))).thenAnswer((_) async => right(buildAccount()));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));

      // Act
      await store.validateAndRegisterAccount(false);

      // Assert
      final created = verify(() => accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
      expect(created.isDefault, isFalse);
      expect(created.isChild, isFalse);
      expect(( store.result as StoreSuccess ).message, "toast.success.account_created");
    } );

    test( 'should expose the create failure and keep the form', () async {
      // Arrange
      when(() => accountUseCase.createUserAccount(any(), user: any(named: "user"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      store.nameController.text = "Bank";

      // Act
      await store.validateAndRegisterAccount(false);

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.server");
      expect(store.nameController.text, "Bank");
      expect(store.isLoading, isFalse);
      verifyNever(() => accountUseCase.getUserAccounts());
    } );
  } );

  group( 'AccountMobx.validateAndRegisterAccount update', () {
    test( 'should expose the update failure and keep the form', () async {
      // Arrange
      when(() => accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.account_father_itself")));
      store.account = buildAccount(id: "main");
      store.isUpdating = true;

      // Act
      await store.validateAndRegisterAccount(false);

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.account_father_itself");
      expect(store.isUpdating, isTrue);
      expect(store.isLoading, isFalse);
    } );
  } );

  group( 'AccountMobx inactive accounts', () {
    List<AccountEntity> inactive() => [buildAccount(id: "old", amount: 700, isBlocked: true)];

    test( 'should load the inactive accounts apart, out of the patrimony', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(inactive()));
      await store.getAccounts();

      // Act
      await store.getInactiveAccounts();
      await store.getInactiveAccounts();

      // Assert
      verify(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).called(1);
      expect(store.isInactiveLoaded, isTrue);
      expect(store.allInactiveAccounts.map((account) => account.id), ["old"]);
      expect(store.patrimony.first.amount, 15000);
      expect(store.allAccounts.map((account) => account.id), isNot(contains("old")));
    } );

    test( 'should expose the inactive load failure without touching the list', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.getInactiveAccounts();

      // Assert
      expect(( store.loadResult as StoreFailure ).message, "toast.error.server");
      expect(store.isInactiveLoaded, isFalse);
      expect(store.inactiveAccountList, isEmpty);
    } );

    test( 'should switch the visible accounts with the filter and load the inactive ones once', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(inactive()));
      await store.getAccounts();

      // Act / Assert
      expect(store.visibleAccounts.map((account) => account.id), ["main", "usd"]);

      await store.setShowInactive(true);
      expect(store.showInactive, isTrue);
      expect(store.visibleAccounts.map((account) => account.id), ["old"]);

      await store.setShowInactive(false);
      expect(store.visibleAccounts.map((account) => account.id), ["main", "usd"]);

      await store.setShowInactive(true);
      verify(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).called(1);
    } );

    test( 'should reload both lists after saving when the inactive ones were loaded', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(inactive()));
      when(() => accountUseCase.updateUserAccount(any(), original: any(named: "original"))).thenAnswer((_) async => right(null));
      await store.getInactiveAccounts();
      store.account = buildAccount(id: "main");
      store.isUpdating = true;
      store.setIsBlocked(value: true);

      // Act
      await store.validateAndRegisterAccount(false);

      // Assert
      final updated = verify(() => accountUseCase.updateUserAccount(captureAny(), original: any(named: "original"))).captured.single as AccountEntity;
      expect(updated.isBlocked, isTrue);
      verify(() => accountUseCase.getUserAccounts()).called(1);
      verify(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).called(2);
      expect(store.isBlocked, isFalse);
    } );

    test( 'should toggle the blocked flag or set the informed value', () {
      // Act / Assert
      store.setIsBlocked();
      expect(store.isBlocked, isTrue);
      store.setIsBlocked();
      expect(store.isBlocked, isFalse);
      store.setIsBlocked(value: true);
      expect(store.isBlocked, isTrue);
    } );

    test( 'should clear the inactive accounts and the filter on reset', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(inactive()));
      await store.setShowInactive(true);

      // Act
      store.reset();

      // Assert
      expect(store.inactiveAccountList, isEmpty);
      expect(store.isInactiveLoaded, isFalse);
      expect(store.showInactive, isFalse);
    } );
  } );

  group( 'AccountMobx.deleteAccount without account', () {
    test( 'should do nothing when no account is informed', () async {
      // Act
      await store.deleteAccount(null);

      // Assert
      expect(store.result, isNull);
      verifyNever(() => accountUseCase.deleteUserAccount(any()));
    } );
  } );

  group( 'AccountMobx with quotations', () {
    late MockQuoteRepo quoteRepo;
    late QuoteMobx quoteMobx;

    setUp( () {
      quoteRepo = MockQuoteRepo();
      quoteMobx = buildQuoteMobx(repo: quoteRepo, clock: FixedClock(DateTime(2026, 11, 19, 12, 30)));
      store = AccountMobx(accountUseCase, typeAccountUseCase, coinUseCase, aggregator, quoteMobx);
      stubQuotes(quoteRepo, rates: [buildRate("USD", "BRL", "5.25"), buildRate("BTC", "BRL", "500000")]);
    } );

    Future<void> loadQuotes() {
      return quoteMobx.loadQuotes(accounts: [...store.allAccounts, ...store.allInactiveAccounts], categories: const [], userCoinAcronym: "BRL");
    }

    test( 'should keep the currencies apart without quotations', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));

      // Act
      await store.getAccounts();

      // Assert
      expect(store.patrimony.map((item) => item.coinAcronym), ["BRL", "USD"]);
    } );

    test( 'should rebuild the active list and convert the patrimony when the quotations arrive', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();

      // Act
      await loadQuotes();

      // Assert
      // R$ 150,00 + USD 20.00 x 5.25 = R$ 255,00 in a single total.
      expect(store.patrimony.single.coinAcronym, "BRL");
      expect(store.patrimony.single.amount, 15000 + 10500);
      expect(store.allAccounts.map((account) => account.id), containsAll(["main", "reserve", "usd"]));
    } );

    test( 'should value the crypto accounts at market when the price arrives', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy([
        buildAccount(id: "investments", isInvestmentAccount: true),
        buildAccount(id: "btc", father: "investments", amount: 100000, isInvestmentAccount: true).copyWith(cryptoTicker: "BTC", qtdStock: 0.5),
      ])));
      await store.getAccounts();

      // Act
      await loadQuotes();

      // Assert
      final father = store.accountList.single;
      expect(father.investmentChildren.single.marketAmountInCents, 25000000);
      expect(father.totalAmount, 25000000);
      expect(store.patrimony.single.amount, 25000000);
    } );

    test( 'should rebuild the inactive list when the quotations arrive', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(aggregator.buildHierarchy([
        buildAccount(id: "old", amount: 1000, isBlocked: true),
        buildAccount(id: "old_usd", father: "old", amount: 1000, coin: usd, isBlocked: true),
      ])));
      await store.getInactiveAccounts();
      expect(store.inactiveAccountList.single.childrenAmount, 0);

      // Act
      await loadQuotes();

      // Assert
      expect(store.inactiveAccountList.single.childrenAmount, 5250);
      expect(store.inactiveAccountList.single.totalAmount, 6250);
      expect(store.allInactiveAccounts, hasLength(2));
    } );

    test( 'should build the hierarchy with the quotations already loaded', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();
      await loadQuotes();

      // Act
      await store.getAccounts(forceRefresh: true);

      // Assert
      expect(store.patrimony.single.amount, 15000 + 10500);
    } );

    test( 'should forget the loaded accounts on reset, even when the quotations change later', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(hierarchy()));
      await store.getAccounts();

      // Act
      store.reset();
      await quoteMobx.loadQuotes(accounts: [buildAccount(coin: usd)], categories: const [], userCoinAcronym: "BRL");

      // Assert
      expect(store.accountList, isEmpty);
      expect(store.inactiveAccountList, isEmpty);
    } );
  } );

  group( 'AccountMobx quantity precision', () {
    const bitcoin = TypeAccountEntity(id: "btc", name: "default_type_account.bitcoin", decimalPlaces: 8, isInvestmentAccount: true, cryptoTicker: "BTC");
    const ethereum = TypeAccountEntity(id: "eth", name: "default_type_account.ethereum", decimalPlaces: 18, isInvestmentAccount: true, cryptoTicker: "ETH");

    test( 'should start with 2 decimal places', () {
      // Act
      store.qtdStockController.updateValue(1.5);

      // Assert
      expect(store.qtdStockController.text, "1.50");
    } );

    test( 'should follow the precision of the selected type', () {
      // Arrange
      runInAction(() => store.typeAccountList.addAll([buildTypeAccount(), bitcoin]));

      // Act
      store.toggleTypeAccountSelection(bitcoin);
      store.qtdStockController.updateValue(0.00000001);

      // Assert
      expect(store.qtdStockController.text, "0.00000001");
      expect(store.qtdStockController.numberValue, 0.00000001);
    } );

    test( 'should cap the precision at 8 places for ETH', () {
      // Arrange
      runInAction(() => store.typeAccountList.add(ethereum));

      // Act
      store.toggleTypeAccountSelection(ethereum);

      // Assert
      expect(store.qtdStockController.text, "0.00000000");
    } );

    test( 'should keep the typed quantity when the precision changes', () {
      // Arrange
      runInAction(() => store.typeAccountList.addAll([buildTypeAccount(), bitcoin]));
      store.qtdStockController.updateValue(2.5);

      // Act
      store.toggleTypeAccountSelection(bitcoin);

      // Assert
      expect(store.qtdStockController.numberValue, 2.5);
      expect(store.qtdStockController.text, "2.50000000");
    } );

    test( 'should go back to 2 decimal places when the fields are cleared', () {
      // Arrange
      runInAction(() => store.typeAccountList.add(bitcoin));
      store.toggleTypeAccountSelection(bitcoin);
      store.qtdStockController.updateValue(0.5);

      // Act
      store.clearFields();

      // Assert
      expect(store.qtdStockController.text, "0.00");
      expect(store.qtdStockController.numberValue, 0);
    } );

    test( 'should use the precision of the account type on update', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([buildTypeAccount(), bitcoin]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      final account = buildAccount(id: "btc", typeAccount: bitcoin.name).copyWith(cryptoTicker: "BTC", qtdStock: 0.00012345);

      // Act
      await store.setAccountData(accountToUpd: account);

      // Assert
      expect(store.qtdStockController.text, "0.00012345");
      expect(store.qtdStockController.numberValue, 0.00012345);
    } );

    test( 'should use 2 decimal places on update when the account type is not found', () async {
      // Arrange
      when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl]));
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right([bitcoin]));
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      final account = buildAccount(id: "stock", typeAccount: "default_type_account.removed").copyWith(qtdStock: 3);

      // Act
      await store.setAccountData(accountToUpd: account);

      // Assert
      expect(store.qtdStockController.text, "3.00");
    } );
  } );

  group( 'AccountMobx load in progress', () {
    test( 'should await the refresh in progress instead of returning the old balances', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([buildAccount(amount: 100)]));
      await store.getAccounts();
      final completer = Completer<Either<Failure, List<AccountEntity>>>();
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) => completer.future);
      final refresh = store.getAccounts(forceRefresh: true);

      // Act
      var isDone = false;
      final read = store.getAccounts().then((_) => isDone = true);
      await pumpEventQueue();

      // Assert
      expect(isDone, isFalse);
      completer.complete(right([buildAccount(amount: 900)]));
      await Future.wait([refresh, read]);
      expect(isDone, isTrue);
      expect(store.allAccounts.single.amountInCents, 900);
      verify(() => accountUseCase.getUserAccounts()).called(2);
    } );

    test( 'should forget the load in progress on reset', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<AccountEntity>>>();
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) => completer.future);
      final pending = store.getAccounts();

      // Act
      store.reset();
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([buildAccount()]));
      await store.getAccounts();

      // Assert
      verify(() => accountUseCase.getUserAccounts()).called(2);
      completer.complete(right(<AccountEntity>[]));
      await pending;
    } );
  } );
}
