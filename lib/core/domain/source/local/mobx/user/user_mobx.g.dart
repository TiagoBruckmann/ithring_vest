// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$UserMobx on _UserMobx, Store {
  Computed<bool>? _$isFinancialHealthReadyComputed;

  @override
  bool get isFinancialHealthReady => (_$isFinancialHealthReadyComputed ??=
          Computed<bool>(() => super.isFinancialHealthReady,
              name: '_UserMobx.isFinancialHealthReady'))
      .value;
  Computed<UserFinancialHealth>? _$financialHealthComputed;

  @override
  UserFinancialHealth get financialHealth => (_$financialHealthComputed ??=
          Computed<UserFinancialHealth>(() => super.financialHealth,
              name: '_UserMobx.financialHealth'))
      .value;

  late final _$userAtom = Atom(name: '_UserMobx.user', context: context);

  @override
  UserEntity get user {
    _$userAtom.reportRead();
    return super.user;
  }

  @override
  set user(UserEntity value) {
    _$userAtom.reportWrite(value, super.user, () {
      super.user = value;
    });
  }

  late final _$greetingAtom =
      Atom(name: '_UserMobx.greeting', context: context);

  @override
  String get greeting {
    _$greetingAtom.reportRead();
    return super.greeting;
  }

  @override
  set greeting(String value) {
    _$greetingAtom.reportWrite(value, super.greeting, () {
      super.greeting = value;
    });
  }

  late final _$resultAtom = Atom(name: '_UserMobx.result', context: context);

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

  late final _$loadUserDataAsyncAction =
      AsyncAction('_UserMobx.loadUserData', context: context);

  @override
  Future<void> loadUserData({bool forceRefresh = false}) {
    return _$loadUserDataAsyncAction
        .run(() => super.loadUserData(forceRefresh: forceRefresh));
  }

  late final _$logoutAsyncAction =
      AsyncAction('_UserMobx.logout', context: context);

  @override
  Future<void> logout() {
    return _$logoutAsyncAction.run(() => super.logout());
  }

  late final _$_UserMobxActionController =
      ActionController(name: '_UserMobx', context: context);

  @override
  void _getGreeting() {
    final _$actionInfo =
        _$_UserMobxActionController.startAction(name: '_UserMobx._getGreeting');
    try {
      return super._getGreeting();
    } finally {
      _$_UserMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setUser(UserEntity newUser) {
    final _$actionInfo =
        _$_UserMobxActionController.startAction(name: '_UserMobx.setUser');
    try {
      return super.setUser(newUser);
    } finally {
      _$_UserMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void advanceRegisterStep() {
    final _$actionInfo = _$_UserMobxActionController.startAction(
        name: '_UserMobx.advanceRegisterStep');
    try {
      return super.advanceRegisterStep();
    } finally {
      _$_UserMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo =
        _$_UserMobxActionController.startAction(name: '_UserMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_UserMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
user: ${user},
greeting: ${greeting},
result: ${result},
isFinancialHealthReady: ${isFinancialHealthReady},
financialHealth: ${financialHealth}
    ''';
  }
}
