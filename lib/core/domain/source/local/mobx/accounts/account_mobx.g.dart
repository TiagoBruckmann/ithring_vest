// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$AccountMobx on _AccountMobx, Store {
  Computed<List<AccountEntity>>? _$allAccountsComputed;

  @override
  List<AccountEntity> get allAccounts => (_$allAccountsComputed ??=
          Computed<List<AccountEntity>>(() => super.allAccounts,
              name: '_AccountMobx.allAccounts'))
      .value;
  Computed<List<CoinAmountEntity>>? _$patrimonyComputed;

  @override
  List<CoinAmountEntity> get patrimony => (_$patrimonyComputed ??=
          Computed<List<CoinAmountEntity>>(() => super.patrimony,
              name: '_AccountMobx.patrimony'))
      .value;
  Computed<AccountEntity?>? _$emergencyReserveAccountComputed;

  @override
  AccountEntity? get emergencyReserveAccount =>
      (_$emergencyReserveAccountComputed ??= Computed<AccountEntity?>(
              () => super.emergencyReserveAccount,
              name: '_AccountMobx.emergencyReserveAccount'))
          .value;
  Computed<AccountEntity?>? _$defaultAccountComputed;

  @override
  AccountEntity? get defaultAccount => (_$defaultAccountComputed ??=
          Computed<AccountEntity?>(() => super.defaultAccount,
              name: '_AccountMobx.defaultAccount'))
      .value;
  Computed<List<AccountEntity>>? _$fatherOptionsComputed;

  @override
  List<AccountEntity> get fatherOptions => (_$fatherOptionsComputed ??=
          Computed<List<AccountEntity>>(() => super.fatherOptions,
              name: '_AccountMobx.fatherOptions'))
      .value;
  Computed<List<AccountEntity>>? _$visibleAccountsComputed;

  @override
  List<AccountEntity> get visibleAccounts => (_$visibleAccountsComputed ??=
          Computed<List<AccountEntity>>(() => super.visibleAccounts,
              name: '_AccountMobx.visibleAccounts'))
      .value;
  Computed<List<AccountEntity>>? _$allInactiveAccountsComputed;

  @override
  List<AccountEntity> get allInactiveAccounts =>
      (_$allInactiveAccountsComputed ??= Computed<List<AccountEntity>>(
              () => super.allInactiveAccounts,
              name: '_AccountMobx.allInactiveAccounts'))
          .value;

  late final _$isLoadedAtom =
      Atom(name: '_AccountMobx.isLoaded', context: context);

  @override
  bool get isLoaded {
    _$isLoadedAtom.reportRead();
    return super.isLoaded;
  }

  @override
  set isLoaded(bool value) {
    _$isLoadedAtom.reportWrite(value, super.isLoaded, () {
      super.isLoaded = value;
    });
  }

  late final _$isLoadingAtom =
      Atom(name: '_AccountMobx.isLoading', context: context);

  @override
  bool get isLoading {
    _$isLoadingAtom.reportRead();
    return super.isLoading;
  }

  @override
  set isLoading(bool value) {
    _$isLoadingAtom.reportWrite(value, super.isLoading, () {
      super.isLoading = value;
    });
  }

  late final _$resultAtom = Atom(name: '_AccountMobx.result', context: context);

  @override
  StoreResult? get result {
    _$resultAtom.reportRead();
    return super.result;
  }

  @override
  set result(StoreResult? value) {
    _$resultAtom.reportWrite(value, super.result, () {
      super.result = value;
    });
  }

  late final _$loadResultAtom =
      Atom(name: '_AccountMobx.loadResult', context: context);

  @override
  StoreResult? get loadResult {
    _$loadResultAtom.reportRead();
    return super.loadResult;
  }

  @override
  set loadResult(StoreResult? value) {
    _$loadResultAtom.reportWrite(value, super.loadResult, () {
      super.loadResult = value;
    });
  }

  late final _$isInactiveLoadedAtom =
      Atom(name: '_AccountMobx.isInactiveLoaded', context: context);

  @override
  bool get isInactiveLoaded {
    _$isInactiveLoadedAtom.reportRead();
    return super.isInactiveLoaded;
  }

  @override
  set isInactiveLoaded(bool value) {
    _$isInactiveLoadedAtom.reportWrite(value, super.isInactiveLoaded, () {
      super.isInactiveLoaded = value;
    });
  }

  late final _$showInactiveAtom =
      Atom(name: '_AccountMobx.showInactive', context: context);

  @override
  bool get showInactive {
    _$showInactiveAtom.reportRead();
    return super.showInactive;
  }

  @override
  set showInactive(bool value) {
    _$showInactiveAtom.reportWrite(value, super.showInactive, () {
      super.showInactive = value;
    });
  }

  late final _$nameControllerAtom =
      Atom(name: '_AccountMobx.nameController', context: context);

  @override
  TextEditingController get nameController {
    _$nameControllerAtom.reportRead();
    return super.nameController;
  }

  @override
  set nameController(TextEditingController value) {
    _$nameControllerAtom.reportWrite(value, super.nameController, () {
      super.nameController = value;
    });
  }

  late final _$amountControllerAtom =
      Atom(name: '_AccountMobx.amountController', context: context);

  @override
  MoneyMaskedTextController get amountController {
    _$amountControllerAtom.reportRead();
    return super.amountController;
  }

  @override
  set amountController(MoneyMaskedTextController value) {
    _$amountControllerAtom.reportWrite(value, super.amountController, () {
      super.amountController = value;
    });
  }

  late final _$qtdStockControllerAtom =
      Atom(name: '_AccountMobx.qtdStockController', context: context);

  @override
  MoneyMaskedTextController get qtdStockController {
    _$qtdStockControllerAtom.reportRead();
    return super.qtdStockController;
  }

  @override
  set qtdStockController(MoneyMaskedTextController value) {
    _$qtdStockControllerAtom.reportWrite(value, super.qtdStockController, () {
      super.qtdStockController = value;
    });
  }

  late final _$rateControllerAtom =
      Atom(name: '_AccountMobx.rateController', context: context);

  @override
  MoneyMaskedTextController get rateController {
    _$rateControllerAtom.reportRead();
    return super.rateController;
  }

  @override
  set rateController(MoneyMaskedTextController value) {
    _$rateControllerAtom.reportWrite(value, super.rateController, () {
      super.rateController = value;
    });
  }

  late final _$defaultCoinAtom =
      Atom(name: '_AccountMobx.defaultCoin', context: context);

  @override
  CoinEntity get defaultCoin {
    _$defaultCoinAtom.reportRead();
    return super.defaultCoin;
  }

  @override
  set defaultCoin(CoinEntity value) {
    _$defaultCoinAtom.reportWrite(value, super.defaultCoin, () {
      super.defaultCoin = value;
    });
  }

  late final _$accountAtom =
      Atom(name: '_AccountMobx.account', context: context);

  @override
  AccountEntity get account {
    _$accountAtom.reportRead();
    return super.account;
  }

  @override
  set account(AccountEntity value) {
    _$accountAtom.reportWrite(value, super.account, () {
      super.account = value;
    });
  }

  late final _$fatherAccountAtom =
      Atom(name: '_AccountMobx.fatherAccount', context: context);

  @override
  AccountEntity get fatherAccount {
    _$fatherAccountAtom.reportRead();
    return super.fatherAccount;
  }

  @override
  set fatherAccount(AccountEntity value) {
    _$fatherAccountAtom.reportWrite(value, super.fatherAccount, () {
      super.fatherAccount = value;
    });
  }

  late final _$isBlockedAtom =
      Atom(name: '_AccountMobx.isBlocked', context: context);

  @override
  bool get isBlocked {
    _$isBlockedAtom.reportRead();
    return super.isBlocked;
  }

  @override
  set isBlocked(bool value) {
    _$isBlockedAtom.reportWrite(value, super.isBlocked, () {
      super.isBlocked = value;
    });
  }

  late final _$isUpdatingAtom =
      Atom(name: '_AccountMobx.isUpdating', context: context);

  @override
  bool get isUpdating {
    _$isUpdatingAtom.reportRead();
    return super.isUpdating;
  }

  @override
  set isUpdating(bool value) {
    _$isUpdatingAtom.reportWrite(value, super.isUpdating, () {
      super.isUpdating = value;
    });
  }

  late final _$getAccountsAsyncAction =
      AsyncAction('_AccountMobx.getAccounts', context: context);

  @override
  Future<void> getAccounts({bool forceRefresh = false}) {
    return _$getAccountsAsyncAction
        .run(() => super.getAccounts(forceRefresh: forceRefresh));
  }

  late final _$_fetchAccountsAsyncAction =
      AsyncAction('_AccountMobx._fetchAccounts', context: context);

  @override
  Future<void> _fetchAccounts() {
    return _$_fetchAccountsAsyncAction.run(() => super._fetchAccounts());
  }

  late final _$getInactiveAccountsAsyncAction =
      AsyncAction('_AccountMobx.getInactiveAccounts', context: context);

  @override
  Future<void> getInactiveAccounts({bool forceRefresh = false}) {
    return _$getInactiveAccountsAsyncAction
        .run(() => super.getInactiveAccounts(forceRefresh: forceRefresh));
  }

  late final _$setShowInactiveAsyncAction =
      AsyncAction('_AccountMobx.setShowInactive', context: context);

  @override
  Future<void> setShowInactive(bool value) {
    return _$setShowInactiveAsyncAction.run(() => super.setShowInactive(value));
  }

  late final _$deleteAccountAsyncAction =
      AsyncAction('_AccountMobx.deleteAccount', context: context);

  @override
  Future<void> deleteAccount(AccountEntity? account) {
    return _$deleteAccountAsyncAction.run(() => super.deleteAccount(account));
  }

  late final _$setAccountDataAsyncAction =
      AsyncAction('_AccountMobx.setAccountData', context: context);

  @override
  Future<void> setAccountData(
      {AccountEntity? accountToUpd, bool isRegisterUser = false}) {
    return _$setAccountDataAsyncAction.run(() => super.setAccountData(
        accountToUpd: accountToUpd, isRegisterUser: isRegisterUser));
  }

  late final _$validateAndRegisterAccountAsyncAction =
      AsyncAction('_AccountMobx.validateAndRegisterAccount', context: context);

  @override
  Future<void> validateAndRegisterAccount(bool isRegister) {
    return _$validateAndRegisterAccountAsyncAction
        .run(() => super.validateAndRegisterAccount(isRegister));
  }

  late final _$_getCoinsAsyncAction =
      AsyncAction('_AccountMobx._getCoins', context: context);

  @override
  Future<void> _getCoins() {
    return _$_getCoinsAsyncAction.run(() => super._getCoins());
  }

  late final _$_getAllTypeAccountsAsyncAction =
      AsyncAction('_AccountMobx._getAllTypeAccounts', context: context);

  @override
  Future<void> _getAllTypeAccounts(bool isRegisterUser) {
    return _$_getAllTypeAccountsAsyncAction
        .run(() => super._getAllTypeAccounts(isRegisterUser));
  }

  late final _$_createAccountAsyncAction =
      AsyncAction('_AccountMobx._createAccount', context: context);

  @override
  Future<void> _createAccount(
      bool isRegister, List<TypeAccountEntity> typeAccounts) {
    return _$_createAccountAsyncAction
        .run(() => super._createAccount(isRegister, typeAccounts));
  }

  late final _$_updateAccountAsyncAction =
      AsyncAction('_AccountMobx._updateAccount', context: context);

  @override
  Future<void> _updateAccount() {
    return _$_updateAccountAsyncAction.run(() => super._updateAccount());
  }

  late final _$_AccountMobxActionController =
      ActionController(name: '_AccountMobx', context: context);

  @override
  void _setIsLoading(bool value) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._setIsLoading');
    try {
      return super._setIsLoading(value);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _applyAccounts(List<AccountEntity>? accounts) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._applyAccounts');
    try {
      return super._applyAccounts(accounts);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _rebuildLists() {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._rebuildLists');
    try {
      return super._rebuildLists();
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _applyInactiveAccounts(List<AccountEntity>? accounts) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._applyInactiveAccounts');
    try {
      return super._applyInactiveAccounts(accounts);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setIsBlocked({bool? value}) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.setIsBlocked');
    try {
      return super.setIsBlocked(value: value);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _setQuantityPrecision(int places) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._setQuantityPrecision');
    try {
      return super._setQuantityPrecision(places);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setFatherAccount(String accountId, {AccountEntity? account}) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.setFatherAccount');
    try {
      return super.setFatherAccount(accountId, account: account);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void toggleTypeAccountSelection(TypeAccountEntity typeAccount) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.toggleTypeAccountSelection');
    try {
      return super.toggleTypeAccountSelection(typeAccount);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setDefaultCoin(CoinEntity coin) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.setDefaultCoin');
    try {
      return super.setDefaultCoin(coin);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearFields() {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.clearFields');
    try {
      return super.clearFields();
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo =
        _$_AccountMobxActionController.startAction(name: '_AccountMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _setCoins(List<CoinEntity> list) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._setCoins');
    try {
      return super._setCoins(list);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _setTypeAccounts(List<TypeAccountEntity> list) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx._setTypeAccounts');
    try {
      return super._setTypeAccounts(list);
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoaded: ${isLoaded},
isLoading: ${isLoading},
result: ${result},
loadResult: ${loadResult},
isInactiveLoaded: ${isInactiveLoaded},
showInactive: ${showInactive},
nameController: ${nameController},
amountController: ${amountController},
qtdStockController: ${qtdStockController},
rateController: ${rateController},
defaultCoin: ${defaultCoin},
account: ${account},
fatherAccount: ${fatherAccount},
isBlocked: ${isBlocked},
isUpdating: ${isUpdating},
allAccounts: ${allAccounts},
patrimony: ${patrimony},
emergencyReserveAccount: ${emergencyReserveAccount},
defaultAccount: ${defaultAccount},
fatherOptions: ${fatherOptions},
visibleAccounts: ${visibleAccounts},
allInactiveAccounts: ${allInactiveAccounts}
    ''';
  }
}
