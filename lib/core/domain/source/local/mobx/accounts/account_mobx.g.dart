// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$AccountMobx on _AccountMobx, Store {
  late final _$totalPatrimonyAmountAtom =
      Atom(name: '_AccountMobx.totalPatrimonyAmount', context: context);

  @override
  double get totalPatrimonyAmount {
    _$totalPatrimonyAmountAtom.reportRead();
    return super.totalPatrimonyAmount;
  }

  @override
  set totalPatrimonyAmount(double value) {
    _$totalPatrimonyAmountAtom.reportWrite(value, super.totalPatrimonyAmount,
        () {
      super.totalPatrimonyAmount = value;
    });
  }

  late final _$defaultAccountAmountAtom =
      Atom(name: '_AccountMobx.defaultAccountAmount', context: context);

  @override
  String get defaultAccountAmount {
    _$defaultAccountAmountAtom.reportRead();
    return super.defaultAccountAmount;
  }

  @override
  set defaultAccountAmount(String value) {
    _$defaultAccountAmountAtom.reportWrite(value, super.defaultAccountAmount,
        () {
      super.defaultAccountAmount = value;
    });
  }

  late final _$emergencyReserveAccountAtom =
      Atom(name: '_AccountMobx.emergencyReserveAccount', context: context);

  @override
  AccountEntity? get emergencyReserveAccount {
    _$emergencyReserveAccountAtom.reportRead();
    return super.emergencyReserveAccount;
  }

  @override
  set emergencyReserveAccount(AccountEntity? value) {
    _$emergencyReserveAccountAtom
        .reportWrite(value, super.emergencyReserveAccount, () {
      super.emergencyReserveAccount = value;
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
  Future<void> getAccounts() {
    return _$getAccountsAsyncAction.run(() => super.getAccounts());
  }

  late final _$deleteAccountAsyncAction =
      AsyncAction('_AccountMobx.deleteAccount', context: context);

  @override
  Future<void> deleteAccount(AccountEntity? account) {
    return _$deleteAccountAsyncAction.run(() => super.deleteAccount(account));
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

  late final _$_getTypeAccountsAsyncAction =
      AsyncAction('_AccountMobx._getTypeAccounts', context: context);

  @override
  Future<void> _getTypeAccounts() {
    return _$_getTypeAccountsAsyncAction.run(() => super._getTypeAccounts());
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
  void setAccountData(AccountEntity? value) {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.setAccountData');
    try {
      return super.setAccountData(value);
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
  void clearCreateCardFields() {
    final _$actionInfo = _$_AccountMobxActionController.startAction(
        name: '_AccountMobx.clearCreateCardFields');
    try {
      return super.clearCreateCardFields();
    } finally {
      _$_AccountMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
totalPatrimonyAmount: ${totalPatrimonyAmount},
defaultAccountAmount: ${defaultAccountAmount},
emergencyReserveAccount: ${emergencyReserveAccount},
isLoading: ${isLoading},
nameController: ${nameController},
amountController: ${amountController},
defaultCoin: ${defaultCoin},
account: ${account},
isUpdating: ${isUpdating}
    ''';
  }
}
