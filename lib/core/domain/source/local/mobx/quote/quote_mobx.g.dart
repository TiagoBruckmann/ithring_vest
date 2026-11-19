// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$QuoteMobx on _QuoteMobx, Store {
  Computed<DateTime?>? _$updatedAtComputed;

  @override
  DateTime? get updatedAt =>
      (_$updatedAtComputed ??= Computed<DateTime?>(() => super.updatedAt,
              name: '_QuoteMobx.updatedAt'))
          .value;

  late final _$snapshotAtom =
      Atom(name: '_QuoteMobx.snapshot', context: context);

  @override
  QuoteSnapshot get snapshot {
    _$snapshotAtom.reportRead();
    return super.snapshot;
  }

  @override
  set snapshot(QuoteSnapshot value) {
    _$snapshotAtom.reportWrite(value, super.snapshot, () {
      super.snapshot = value;
    });
  }

  late final _$isLoadingAtom =
      Atom(name: '_QuoteMobx.isLoading', context: context);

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

  late final _$hasFailedAtom =
      Atom(name: '_QuoteMobx.hasFailed', context: context);

  @override
  bool get hasFailed {
    _$hasFailedAtom.reportRead();
    return super.hasFailed;
  }

  @override
  set hasFailed(bool value) {
    _$hasFailedAtom.reportWrite(value, super.hasFailed, () {
      super.hasFailed = value;
    });
  }

  late final _$_fetchAsyncAction =
      AsyncAction('_QuoteMobx._fetch', context: context);

  @override
  Future<void> _fetch(QuoteRequest request) {
    return _$_fetchAsyncAction.run(() => super._fetch(request));
  }

  late final _$_QuoteMobxActionController =
      ActionController(name: '_QuoteMobx', context: context);

  @override
  void _applyResponse(
      QuoteRequest request, DateTime attemptAt, QuoteSnapshot? result) {
    final _$actionInfo = _$_QuoteMobxActionController.startAction(
        name: '_QuoteMobx._applyResponse');
    try {
      return super._applyResponse(request, attemptAt, result);
    } finally {
      _$_QuoteMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo =
        _$_QuoteMobxActionController.startAction(name: '_QuoteMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_QuoteMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
snapshot: ${snapshot},
isLoading: ${isLoading},
hasFailed: ${hasFailed},
updatedAt: ${updatedAt}
    ''';
  }
}
