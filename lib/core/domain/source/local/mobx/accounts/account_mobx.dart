import 'package:flutter/widgets.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_amount_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'account_mobx.g.dart';

@lazySingleton
class AccountMobx extends _AccountMobx with _$AccountMobx {
  AccountMobx( super.accountUseCase, super.typeAccountUseCase, super.coinUseCase, super.aggregator, super.quoteMobx );
}

abstract class _AccountMobx with Store {

  final AccountUseCase _accountUseCase;
  final TypeAccountUseCase _typeAccountUseCase;
  final CoinUseCase _coinUseCase;
  final AccountAggregator _aggregator;
  final QuoteMobx _quoteMobx;

  _AccountMobx( this._accountUseCase, this._typeAccountUseCase, this._coinUseCase, this._aggregator, this._quoteMobx ) {
    // The aggregators depend on the quotations: rebuild the lists when they change. The store
    // is a singleton of the whole app, so the reaction lives as long as it.
    reaction(( _ ) => _quoteMobx.snapshot, ( _ ) => _rebuildLists());
  }

  /// Accounts as loaded (flat, without quotation), so the lists can be rebuilt with new quotations.
  List<AccountEntity> _activeAccounts = const [];
  List<AccountEntity> _inactiveAccounts = const [];

  /// Accounts organized as father -> children (see [AccountAggregator]).
  ObservableList<AccountEntity> accountList = ObservableList();

  @observable
  bool isLoaded = false;

  @observable
  bool isLoading = false;

  /// Result of the form actions (create, update, delete).
  @observable
  StoreResult? result;

  /// Failure while loading the list, shown by the pages that display it.
  @observable
  StoreResult? loadResult;

  /// Fathers and children in a single list.
  @computed
  List<AccountEntity> get allAccounts => _aggregator.flatten(accountList);

  /// Patrimony in the user's currency first; currencies without a quotation stay apart, each
  /// in its own currency.
  @computed
  List<CoinAmountEntity> get patrimony => _aggregator.totalsByCoin(accountList, userCoin: _userCoin(), quotes: _quoteMobx.snapshot);

  @computed
  AccountEntity? get emergencyReserveAccount => _aggregator.findEmergencyReserve(accountList);

  @computed
  AccountEntity? get defaultAccount {
    for ( final account in allAccounts ) {
      if ( account.isDefault ) {
        return account;
      }
    }

    return null;
  }

  /// Accounts that can be a father: only independent accounts (no grandchildren) and never
  /// the account being edited.
  @computed
  List<AccountEntity> get fatherOptions {
    return accountList
        .where((item) => !item.isChild && item.id != account.id)
        .toList();
  }

  @action
  void _setIsLoading( bool value ) => isLoading = value;

  @action
  Future<void> getAccounts({ bool forceRefresh = false }) async {
    final pending = _accountsRequest;
    if ( pending != null && !forceRefresh ) {
      return pending;
    }

    if ( isLoaded && !forceRefresh ) {
      return;
    }

    final request = _fetchAccounts();
    _accountsRequest = request;
    try {
      await request;
    } finally {
      if ( identical(_accountsRequest, request) ) {
        _accountsRequest = null;
      }
    }
  }

  /// Load in progress, awaited by the callers that arrive before it ends (e.g. the release form
  /// opened while the accounts are refreshed after a release), so they never read old balances.
  Future<void>? _accountsRequest;

  @action
  Future<void> _fetchAccounts() async {
    final response = await _accountUseCase.getUserAccounts();
    _applyAccounts(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( accounts ) => accounts,
    ));
  }

  @action
  void _applyAccounts( List<AccountEntity>? accounts ) {
    if ( accounts == null ) {
      return;
    }

    _activeAccounts = _aggregator.flatten(accounts);
    accountList
      ..clear()
      ..addAll(_withQuotes(_activeAccounts));
    isLoaded = true;
  }

  @action
  void _rebuildLists() {
    accountList
      ..clear()
      ..addAll(_withQuotes(_activeAccounts));
    inactiveAccountList
      ..clear()
      ..addAll(_withQuotes(_inactiveAccounts));
  }

  List<AccountEntity> _withQuotes( List<AccountEntity> accounts ) {
    return _aggregator.buildHierarchy(accounts, quotes: _quoteMobx.snapshot);
  }

  /// ***********************
  /// CONTAS INATIVAS
  /// ***********************

  /// Inactive accounts are kept apart, so they never enter the aggregators, the patrimony or
  /// the financial health.
  ObservableList<AccountEntity> inactiveAccountList = ObservableList();

  @observable
  bool isInactiveLoaded = false;

  /// Wallet filter: false shows the active accounts, true the inactive ones.
  @observable
  bool showInactive = false;

  @computed
  List<AccountEntity> get visibleAccounts => ( showInactive ) ? inactiveAccountList : accountList;

  @computed
  List<AccountEntity> get allInactiveAccounts => _aggregator.flatten(inactiveAccountList);

  @action
  Future<void> getInactiveAccounts({ bool forceRefresh = false }) async {
    if ( isInactiveLoaded && !forceRefresh ) {
      return;
    }

    final response = await _accountUseCase.getUserAccounts(isBlockedFilter: true);
    _applyInactiveAccounts(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( accounts ) => accounts,
    ));
  }

  @action
  void _applyInactiveAccounts( List<AccountEntity>? accounts ) {
    if ( accounts == null ) {
      return;
    }

    _inactiveAccounts = _aggregator.flatten(accounts);
    inactiveAccountList
      ..clear()
      ..addAll(_withQuotes(_inactiveAccounts));
    isInactiveLoaded = true;
  }

  @action
  Future<void> setShowInactive( bool value ) async {
    showInactive = value;
    if ( value ) {
      await getInactiveAccounts();
    }
  }

  /// An account may move between the active and inactive lists after being saved.
  Future<void> _refreshAccounts() async {
    await getAccounts(forceRefresh: true);
    if ( isInactiveLoaded ) {
      await getInactiveAccounts(forceRefresh: true);
    }
  }

  @action
  Future<void> deleteAccount( AccountEntity? account ) async {
    if ( account == null ) {
      return;
    }

    _setIsLoading(true);
    final response = await _accountUseCase.deleteUserAccount(account);

    await response.fold(
      ( failure ) async {
        result = StoreFailure(failure.message);
      },
      ( _ ) async {
        clearFields();
        await _refreshAccounts();
        result = const StoreSuccess("toast.success.account_deleted");
      },
    );
    _setIsLoading(false);
  }

  /// ***********************
  /// REGISTRO DA CONTA
  /// ***********************

  @observable
  TextEditingController nameController = TextEditingController();

  @observable
  MoneyMaskedTextController amountController = Session.fieldsFormatter.moneyController(0);

  @observable
  MoneyMaskedTextController qtdStockController = Session.fieldsFormatter.qtdStockController(0);

  @observable
  MoneyMaskedTextController rateController = Session.fieldsFormatter.percentageController(0);

  ObservableList<TypeAccountEntity> typeAccountList = ObservableList();

  @observable
  CoinEntity defaultCoin = const CoinEntity.defaultBrl();

  ObservableList<CoinEntity> coins = ObservableList();

  @observable
  AccountEntity account = const AccountEntity.empty();

  @observable
  AccountEntity fatherAccount = const AccountEntity.empty();

  @observable
  bool isBlocked = false;

  @observable
  bool isUpdating = false;

  @action
  Future<void> setAccountData({ AccountEntity? accountToUpd, bool isRegisterUser = false }) async {
    await Future.wait([
      _getCoins(),
      _getAllTypeAccounts(isRegisterUser),
      if ( !isRegisterUser ) getAccounts(),
    ]);

    if ( accountToUpd == null ) {
      // The store is created before the user is known (splash), so the amount mask may still have
      // no currency; parsing that text with the currency separators would store the value x100.
      setDefaultCoin(_userCoin());
      return;
    }

    // The currency is identified by the ISO code, never by the symbol.
    final coin = coins.firstWhere(
      (coin) => coin.acronym == accountToUpd.coinAcronym,
      orElse: () => CoinEntity(
        name: "coins.${accountToUpd.coinAcronym ?? ""}",
        acronym: accountToUpd.coinAcronym ?? "",
        symbol: accountToUpd.coinSymbol ?? "",
        thousandSeparator: accountToUpd.thousandSeparator ?? "",
        decimalSeparator: accountToUpd.decimalSeparator ?? "",
        decimalPlaces: accountToUpd.decimalPlaces,
      ),
    );

    account = accountToUpd;

    setFatherAccount(accountToUpd.father);
    nameController.text = account.name;
    setDefaultCoin(coin);
    amountController.updateValue(Session.coinFormatter.intToDouble(account.amountInCents));
    final typeIndex = typeAccountList.indexWhere((type) => type.name == accountToUpd.typeAccount);
    _setQuantityPrecision(( typeIndex.isNegative ) ? 2 : typeAccountList[typeIndex].quantityPlaces);
    qtdStockController.updateValue(account.qtdStock);
    rateController.updateValue(Session.coinFormatter.intToDouble(account.rate));
    isBlocked = account.isBlocked;
    isUpdating = true;
  }

  @action
  void setIsBlocked({ bool? value }) => isBlocked = value ?? !isBlocked;

  /// The quantity field follows the precision of the type (e.g. 8 places for BTC).
  @action
  void _setQuantityPrecision( int places ) {
    qtdStockController = Session.fieldsFormatter.qtdStockController(qtdStockController.numberValue, precision: places);
  }

  /// [accountId] empty (or [account] empty) makes the new account independent.
  @action
  void setFatherAccount( String accountId, { AccountEntity? account }) {
    if ( account != null ) {
      fatherAccount = account;
      return;
    }

    final index = accountList.indexWhere((item) => item.id == accountId);
    fatherAccount = ( index.isNegative ) ? const AccountEntity.empty() : accountList[index];
  }

  @action
  void toggleTypeAccountSelection( TypeAccountEntity typeAccount ) {
    typeAccount = typeAccount.copyWith(isSelected: !typeAccount.isSelected);

    final list = List<TypeAccountEntity>.from(typeAccountList);
    final oldIndexSelectedItem = list.indexWhere((item) => item.isSelected);
    if ( !oldIndexSelectedItem.isNegative ) {
      final oldItem = list[oldIndexSelectedItem];
      list[oldIndexSelectedItem] = oldItem.copyWith(isSelected: !oldItem.isSelected);
    }

    final typeAccountIndex = list.indexWhere((element) => element.id == typeAccount.id);
    if ( !typeAccountIndex.isNegative ) {
      list[typeAccountIndex] = typeAccount;
    }

    account = account.copyWith(isInvestmentAccount: typeAccount.isInvestmentAccount, hasRate: typeAccount.hasRate, hasQtdStock: typeAccount.hasQtdStock);
    _setQuantityPrecision(typeAccount.quantityPlaces);

    typeAccountList.clear();
    typeAccountList.addAll(list);
  }

  @action
  void setDefaultCoin( CoinEntity coin ) {
    defaultCoin = coin;
    amountController = Session.fieldsFormatter.moneyController(
      amountController.numberValue,
      leftSymbol: defaultCoin.symbol,
      thousandSeparator: defaultCoin.thousandSeparator,
      decimalSeparator: defaultCoin.decimalSeparator,
      precision: defaultCoin.decimalPlaces,
    );
  }

  /// The form must be validated by the UI before calling this method.
  @action
  Future<void> validateAndRegisterAccount( bool isRegister ) async {
    if ( isUpdating ) {
      return _updateAccount();
    }

    final list = List<TypeAccountEntity>.of(typeAccountList);
    list.retainWhere((item) => item.isSelected);

    if ( list.isEmpty ) {
      result = const StoreFailure("validations.required.type_account");
      return;
    }

    return _createAccount(isRegister, list);
  }

  @action
  void clearFields() {
    nameController.clear();
    qtdStockController = Session.fieldsFormatter.qtdStockController(0);
    rateController.updateValue(0);
    setDefaultCoin(_userCoin());
    amountController.updateValue(0);
    account = const AccountEntity.empty();
    fatherAccount = const AccountEntity.empty();
    isBlocked = false;
    isUpdating = false;

    final list = List<TypeAccountEntity>.from(typeAccountList);
    final oldIndexSelectedItem = list.indexWhere((item) => item.isSelected);
    if ( !oldIndexSelectedItem.isNegative ) {
      final oldItem = list[oldIndexSelectedItem];
      list[oldIndexSelectedItem] = oldItem.copyWith(isSelected: !oldItem.isSelected);
    }

    typeAccountList.clear();
    typeAccountList.addAll(list);
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    clearFields();
    accountList.clear();
    inactiveAccountList.clear();
    _activeAccounts = const [];
    _inactiveAccounts = const [];
    typeAccountList.clear();
    coins.clear();
    isLoaded = false;
    _accountsRequest = null;
    isInactiveLoaded = false;
    showInactive = false;
    isLoading = false;
    result = null;
    loadResult = null;
  }

  /// New accounts start with the user's main currency.
  CoinEntity _userCoin() {
    final user = Session.user;
    if ( user.coinAcronym.trim().isEmpty ) {
      return const CoinEntity.defaultBrl();
    }

    return CoinEntity(
      name: "coins.${user.coinAcronym}",
      acronym: user.coinAcronym,
      symbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
    );
  }

  @action
  Future<void> _getCoins() async {
    if ( coins.length > 1 ) {
      return;
    }

    final response = await _coinUseCase.getCoins();
    _setCoins(response.fold(
      ( failure ) {
        result = StoreFailure(failure.message);
        return [const CoinEntity.defaultBrl()];
      },
      ( coinsList ) => coinsList,
    ));
  }

  @action
  void _setCoins( List<CoinEntity> list ) {
    coins
      ..clear()
      ..addAll(list);
  }

  @action
  Future<void> _getAllTypeAccounts( bool isRegisterUser ) async {
    final response = ( isRegisterUser )
        ? await _typeAccountUseCase.getUserRegisterTypeAccounts()
        : await _typeAccountUseCase.getAllTypeAccounts();

    _setTypeAccounts(response.fold(
      ( failure ) {
        result = StoreFailure(failure.message);
        return [];
      },
      ( typeAccounts ) => typeAccounts,
    ));
  }

  @action
  void _setTypeAccounts( List<TypeAccountEntity> list ) {
    typeAccountList
      ..clear()
      ..addAll(list);
  }

  @action
  Future<void> _createAccount( bool isRegister, List<TypeAccountEntity> typeAccounts ) async {
    _setIsLoading(true);

    final newAccount = AccountEntity.createAccount(
      nameController.text.trim(),
      amountController.text,
      defaultCoin,
      typeAccounts.first,
      isDefaultAccount: isRegister,
      qtdStock: qtdStockController.numberValue,
      rate: rateController.numberValue,
      father: fatherAccount.id,
    );

    final response = await _accountUseCase.createUserAccount(newAccount, user: Session.user);

    await response.fold(
      ( failure ) async {
        result = StoreFailure(failure.message);
      },
      ( _ ) async {
        clearFields();
        await _refreshAccounts();
        result = StoreSuccess(isRegister ? "toast.success.account_created_register_user" : "toast.success.account_created");
      },
    );
    _setIsLoading(false);
  }

  @action
  Future<void> _updateAccount() async {
    _setIsLoading(true);

    final updatedAccount = account.copyWith(
      amount: Session.coinFormatter.maskToInt(
        amountController.text,
        thousandSeparator: defaultCoin.thousandSeparator,
        decimalSeparator: defaultCoin.decimalSeparator,
      ),
      isBlocked: isBlocked,
      qtdStock: qtdStockController.numberValue,
      rate: Session.coinFormatter.doubleToInt(rateController.numberValue),
    );

    final response = await _accountUseCase.updateUserAccount(updatedAccount, original: account);

    await response.fold(
      ( failure ) async {
        result = StoreFailure(failure.message);
      },
      ( _ ) async {
        clearFields();
        await _refreshAccounts();
        result = const StoreSuccess("toast.success.account_updated");
      },
    );
    _setIsLoading(false);
  }

}
