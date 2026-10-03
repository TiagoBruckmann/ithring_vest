// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$CardMobx on _CardMobx, Store {
  late final _$isLoadingAtom =
      Atom(name: '_CardMobx.isLoading', context: context);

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
      Atom(name: '_CardMobx.nameController', context: context);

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

  late final _$limitControllerAtom =
      Atom(name: '_CardMobx.limitController', context: context);

  @override
  MoneyMaskedTextController get limitController {
    _$limitControllerAtom.reportRead();
    return super.limitController;
  }

  @override
  set limitController(MoneyMaskedTextController value) {
    _$limitControllerAtom.reportWrite(value, super.limitController, () {
      super.limitController = value;
    });
  }

  late final _$cardAtom = Atom(name: '_CardMobx.card', context: context);

  @override
  CardEntity get card {
    _$cardAtom.reportRead();
    return super.card;
  }

  @override
  set card(CardEntity value) {
    _$cardAtom.reportWrite(value, super.card, () {
      super.card = value;
    });
  }

  late final _$selectedAccountAtom =
      Atom(name: '_CardMobx.selectedAccount', context: context);

  @override
  AccountEntity get selectedAccount {
    _$selectedAccountAtom.reportRead();
    return super.selectedAccount;
  }

  @override
  set selectedAccount(AccountEntity value) {
    _$selectedAccountAtom.reportWrite(value, super.selectedAccount, () {
      super.selectedAccount = value;
    });
  }

  late final _$closedDateAtom =
      Atom(name: '_CardMobx.closedDate', context: context);

  @override
  int get closedDate {
    _$closedDateAtom.reportRead();
    return super.closedDate;
  }

  @override
  set closedDate(int value) {
    _$closedDateAtom.reportWrite(value, super.closedDate, () {
      super.closedDate = value;
    });
  }

  late final _$dueDateAtom = Atom(name: '_CardMobx.dueDate', context: context);

  @override
  int get dueDate {
    _$dueDateAtom.reportRead();
    return super.dueDate;
  }

  @override
  set dueDate(int value) {
    _$dueDateAtom.reportWrite(value, super.dueDate, () {
      super.dueDate = value;
    });
  }

  late final _$isUpdatingAtom =
      Atom(name: '_CardMobx.isUpdating', context: context);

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

  late final _$isCardActiveAtom =
      Atom(name: '_CardMobx.isCardActive', context: context);

  @override
  bool get isCardActive {
    _$isCardActiveAtom.reportRead();
    return super.isCardActive;
  }

  @override
  set isCardActive(bool value) {
    _$isCardActiveAtom.reportWrite(value, super.isCardActive, () {
      super.isCardActive = value;
    });
  }

  late final _$getCardsAsyncAction =
      AsyncAction('_CardMobx.getCards', context: context);

  @override
  Future<void> getCards() {
    return _$getCardsAsyncAction.run(() => super.getCards());
  }

  late final _$skipCreditCardAsyncAction =
      AsyncAction('_CardMobx.skipCreditCard', context: context);

  @override
  Future<void> skipCreditCard() {
    return _$skipCreditCardAsyncAction.run(() => super.skipCreditCard());
  }

  late final _$validateAndRegisterCardAsyncAction =
      AsyncAction('_CardMobx.validateAndRegisterCard', context: context);

  @override
  Future<void> validateAndRegisterCard(bool isRegister) {
    return _$validateAndRegisterCardAsyncAction
        .run(() => super.validateAndRegisterCard(isRegister));
  }

  late final _$_updCardAsyncAction =
      AsyncAction('_CardMobx._updCard', context: context);

  @override
  Future<void> _updCard(bool isRegister) {
    return _$_updCardAsyncAction.run(() => super._updCard(isRegister));
  }

  late final _$_CardMobxActionController =
      ActionController(name: '_CardMobx', context: context);

  @override
  void _setIsLoading(bool value) {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx._setIsLoading');
    try {
      return super._setIsLoading(value);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setCardData(CardEntity? value) {
    final _$actionInfo =
        _$_CardMobxActionController.startAction(name: '_CardMobx.setCardData');
    try {
      return super.setCardData(value);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  List<int> getDaysList() {
    final _$actionInfo =
        _$_CardMobxActionController.startAction(name: '_CardMobx.getDaysList');
    try {
      return super.getDaysList();
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setIsActiveCard({bool? value}) {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx.setIsActiveCard');
    try {
      return super.setIsActiveCard(value: value);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void selectClosedDate(int day) {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx.selectClosedDate');
    try {
      return super.selectClosedDate(day);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void selectDueDate(int day) {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx.selectDueDate');
    try {
      return super.selectDueDate(day);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void selectAccount(AccountEntity value) {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx.selectAccount');
    try {
      return super.selectAccount(value);
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearCreateCardFields() {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx.clearCreateCardFields');
    try {
      return super.clearCreateCardFields();
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void _goToDashboard() {
    final _$actionInfo = _$_CardMobxActionController.startAction(
        name: '_CardMobx._goToDashboard');
    try {
      return super._goToDashboard();
    } finally {
      _$_CardMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoading: ${isLoading},
nameController: ${nameController},
limitController: ${limitController},
card: ${card},
selectedAccount: ${selectedAccount},
closedDate: ${closedDate},
dueDate: ${dueDate},
isUpdating: ${isUpdating},
isCardActive: ${isCardActive}
    ''';
  }
}
