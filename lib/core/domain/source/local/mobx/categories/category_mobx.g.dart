// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$CategoryMobx on _CategoryMobx, Store {
  Computed<CategoryTotals>? _$totalsComputed;

  @override
  CategoryTotals get totals =>
      (_$totalsComputed ??= Computed<CategoryTotals>(() => super.totals,
              name: '_CategoryMobx.totals'))
          .value;
  Computed<int>? _$revenueAmountComputed;

  @override
  int get revenueAmount =>
      (_$revenueAmountComputed ??= Computed<int>(() => super.revenueAmount,
              name: '_CategoryMobx.revenueAmount'))
          .value;
  Computed<int>? _$expenseAmountComputed;

  @override
  int get expenseAmount =>
      (_$expenseAmountComputed ??= Computed<int>(() => super.expenseAmount,
              name: '_CategoryMobx.expenseAmount'))
          .value;

  late final _$isLoadedAtom =
      Atom(name: '_CategoryMobx.isLoaded', context: context);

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
      Atom(name: '_CategoryMobx.loadResult', context: context);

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

  late final _$loadedMonthKeyAtom =
      Atom(name: '_CategoryMobx.loadedMonthKey', context: context);

  @override
  String get loadedMonthKey {
    _$loadedMonthKeyAtom.reportRead();
    return super.loadedMonthKey;
  }

  @override
  set loadedMonthKey(String value) {
    _$loadedMonthKeyAtom.reportWrite(value, super.loadedMonthKey, () {
      super.loadedMonthKey = value;
    });
  }

  late final _$getCategoriesAsyncAction =
      AsyncAction('_CategoryMobx.getCategories', context: context);

  @override
  Future<void> getCategories({bool forceRefresh = false}) {
    return _$getCategoriesAsyncAction
        .run(() => super.getCategories(forceRefresh: forceRefresh));
  }

  late final _$_fetchCategoriesAsyncAction =
      AsyncAction('_CategoryMobx._fetchCategories', context: context);

  @override
  Future<void> _fetchCategories() {
    return _$_fetchCategoriesAsyncAction.run(() => super._fetchCategories());
  }

  late final _$_CategoryMobxActionController =
      ActionController(name: '_CategoryMobx', context: context);

  @override
  void _applyCategories(List<CategoryEntity>? categories, String monthKey) {
    final _$actionInfo = _$_CategoryMobxActionController.startAction(
        name: '_CategoryMobx._applyCategories');
    try {
      return super._applyCategories(categories, monthKey);
    } finally {
      _$_CategoryMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo = _$_CategoryMobxActionController.startAction(
        name: '_CategoryMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_CategoryMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoaded: ${isLoaded},
loadResult: ${loadResult},
loadedMonthKey: ${loadedMonthKey},
totals: ${totals},
revenueAmount: ${revenueAmount},
expenseAmount: ${expenseAmount}
    ''';
  }
}
