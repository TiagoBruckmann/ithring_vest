// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'release_mobx.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$ReleaseMobx on _ReleaseMobx, Store {
  late final _$isLoadedAtom =
      Atom(name: '_ReleaseMobx.isLoaded', context: context);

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
      Atom(name: '_ReleaseMobx.loadResult', context: context);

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

  late final _$getLastReleasesAsyncAction =
      AsyncAction('_ReleaseMobx.getLastReleases', context: context);

  @override
  Future<void> getLastReleases({bool forceRefresh = false}) {
    return _$getLastReleasesAsyncAction
        .run(() => super.getLastReleases(forceRefresh: forceRefresh));
  }

  late final _$_ReleaseMobxActionController =
      ActionController(name: '_ReleaseMobx', context: context);

  @override
  void _applyReleases(List<ReleaseEntity>? releases) {
    final _$actionInfo = _$_ReleaseMobxActionController.startAction(
        name: '_ReleaseMobx._applyReleases');
    try {
      return super._applyReleases(releases);
    } finally {
      _$_ReleaseMobxActionController.endAction(_$actionInfo);
    }
  }

  @override
  void reset() {
    final _$actionInfo =
        _$_ReleaseMobxActionController.startAction(name: '_ReleaseMobx.reset');
    try {
      return super.reset();
    } finally {
      _$_ReleaseMobxActionController.endAction(_$actionInfo);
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
