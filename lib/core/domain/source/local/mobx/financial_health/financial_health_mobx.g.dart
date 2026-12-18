// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'financial_health_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$FinancialHealthMobx on _FinancialHealthMobx, Store {
  Computed<bool>? _$isReadyComputed;

  @override
  bool get isReady => (_$isReadyComputed ??= Computed<bool>(() => super.isReady,
          name: '_FinancialHealthMobx.isReady'))
      .value;
  Computed<FinancialHealthEvaluationEntity?>? _$evaluationComputed;

  @override
  FinancialHealthEvaluationEntity? get evaluation => (_$evaluationComputed ??=
          Computed<FinancialHealthEvaluationEntity?>(() => super.evaluation,
              name: '_FinancialHealthMobx.evaluation'))
      .value;
  Computed<List<FinancialHealthRecordEntity>>? _$progressComputed;

  @override
  List<FinancialHealthRecordEntity> get progress => (_$progressComputed ??=
          Computed<List<FinancialHealthRecordEntity>>(() => super.progress,
              name: '_FinancialHealthMobx.progress'))
      .value;

  late final _$userAtom =
      Atom(name: '_FinancialHealthMobx.user', context: context);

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

  late final _$completedMonthsAtom =
      Atom(name: '_FinancialHealthMobx.completedMonths', context: context);

  @override
  List<MonthlySummaryEntity> get completedMonths {
    _$completedMonthsAtom.reportRead();
    return super.completedMonths;
  }

  @override
  set completedMonths(List<MonthlySummaryEntity> value) {
    _$completedMonthsAtom.reportWrite(value, super.completedMonths, () {
      super.completedMonths = value;
    });
  }

  late final _$historyAtom =
      Atom(name: '_FinancialHealthMobx.history', context: context);

  @override
  List<FinancialHealthRecordEntity> get history {
    _$historyAtom.reportRead();
    return super.history;
  }

  @override
  set history(List<FinancialHealthRecordEntity> value) {
    _$historyAtom.reportWrite(value, super.history, () {
      super.history = value;
    });
  }

  late final _$isLoadedAtom =
      Atom(name: '_FinancialHealthMobx.isLoaded', context: context);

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

  late final _$isHistoryLoadedAtom =
      Atom(name: '_FinancialHealthMobx.isHistoryLoaded', context: context);

  @override
  bool get isHistoryLoaded {
    _$isHistoryLoadedAtom.reportRead();
    return super.isHistoryLoaded;
  }

  @override
  set isHistoryLoaded(bool value) {
    _$isHistoryLoadedAtom.reportWrite(value, super.isHistoryLoaded, () {
      super.isHistoryLoaded = value;
    });
  }

  late final _$loadResultAtom =
      Atom(name: '_FinancialHealthMobx.loadResult', context: context);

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

  late final _$loadAsyncAction =
      AsyncAction('_FinancialHealthMobx.load', context: context);

  @override
  Future<void> load({required UserEntity user, bool forceRefresh = false}) {
    return _$loadAsyncAction
        .run(() => super.load(user: user, forceRefresh: forceRefresh));
  }

  late final _$_fetchAsyncAction =
      AsyncAction('_FinancialHealthMobx._fetch', context: context);

  @override
  Future<void> _fetch({required bool forceRefresh}) {
    return _$_fetchAsyncAction
        .run(() => super._fetch(forceRefresh: forceRefresh));
  }

  late final _$_saveCurrentMonthAsyncAction =
      AsyncAction('_FinancialHealthMobx._saveCurrentMonth', context: context);

  @override
  Future<void> _saveCurrentMonth() {
    return _$_saveCurrentMonthAsyncAction.run(() => super._saveCurrentMonth());
  }

  late final _$_FinancialHealthMobxActionController =
      ActionController(name: '_FinancialHealthMobx', context: context);

  @override
  void reset() {
    final _$actionInfo = _$_FinancialHealthMobxActionController.startAction(
        name: '_FinancialHealthMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_FinancialHealthMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
user: ${user},
completedMonths: ${completedMonths},
history: ${history},
isLoaded: ${isLoaded},
isHistoryLoaded: ${isHistoryLoaded},
loadResult: ${loadResult},
isReady: ${isReady},
evaluation: ${evaluation},
progress: ${progress}
    ''';
  }
}
