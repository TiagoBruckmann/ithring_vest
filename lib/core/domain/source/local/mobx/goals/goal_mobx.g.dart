// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'goal_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$GoalMobx on _GoalMobx, Store {
  late final _$isLoadedAtom =
      Atom(name: '_GoalMobx.isLoaded', context: context);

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
      Atom(name: '_GoalMobx.loadResult', context: context);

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

  late final _$getGoalsAsyncAction =
      AsyncAction('_GoalMobx.getGoals', context: context);

  @override
  Future<void> getGoals({bool forceRefresh = false}) {
    return _$getGoalsAsyncAction
        .run(() => super.getGoals(forceRefresh: forceRefresh));
  }

  late final _$_fetchAsyncAction =
      AsyncAction('_GoalMobx._fetch', context: context);

  @override
  Future<void> _fetch() {
    return _$_fetchAsyncAction.run(() => super._fetch());
  }

  late final _$_GoalMobxActionController =
      ActionController(name: '_GoalMobx', context: context);

  @override
  void _applyGoals(List<GoalEntity>? values) {
    final _$actionInfo =
        _$_GoalMobxActionController.startAction(name: '_GoalMobx._applyGoals');
    try {
      return super._applyGoals(values);
    } finally {
      _$_GoalMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo =
        _$_GoalMobxActionController.startAction(name: '_GoalMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_GoalMobxActionController.endAction(_$actionInfo);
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
