// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_method_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$PaymentMethodMobx on _PaymentMethodMobx, Store {
  late final _$isLoadedAtom =
      Atom(name: '_PaymentMethodMobx.isLoaded', context: context);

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

  late final _$loadResultAtom =
      Atom(name: '_PaymentMethodMobx.loadResult', context: context);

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

  late final _$getPaymentMethodsAsyncAction =
      AsyncAction('_PaymentMethodMobx.getPaymentMethods', context: context);

  @override
  Future<void> getPaymentMethods({bool forceRefresh = false}) {
    return _$getPaymentMethodsAsyncAction
        .run(() => super.getPaymentMethods(forceRefresh: forceRefresh));
  }

  late final _$_fetchAsyncAction =
      AsyncAction('_PaymentMethodMobx._fetch', context: context);

  @override
  Future<void> _fetch() {
    return _$_fetchAsyncAction.run(() => super._fetch());
  }

  late final _$_PaymentMethodMobxActionController =
      ActionController(name: '_PaymentMethodMobx', context: context);

  @override
  void _applyPaymentMethods(List<PaymentMethodEntity>? methods) {
    final _$actionInfo = _$_PaymentMethodMobxActionController.startAction(
        name: '_PaymentMethodMobx._applyPaymentMethods');
    try {
      return super._applyPaymentMethods(methods);
    } finally {
      _$_PaymentMethodMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo = _$_PaymentMethodMobxActionController.startAction(
        name: '_PaymentMethodMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_PaymentMethodMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoaded: ${isLoaded},
loadResult: ${loadResult}
    ''';
  }
}
