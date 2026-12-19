import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:mobx/mobx.dart';

part 'goal_mobx.g.dart';

/// Financial goals of the user, loaded once per session (and again after a change).
@lazySingleton
class GoalMobx extends _GoalMobx with _$GoalMobx {
  GoalMobx( super.goalUseCase );
}

abstract class _GoalMobx with Store {

  final GoalUseCase _goalUseCase;

  _GoalMobx( this._goalUseCase );

  ObservableList<GoalEntity> goals = ObservableList();

  @observable
  bool isLoaded = false;

  @observable
  StoreResult? loadResult;

  /// Load in progress, awaited by the callers that arrive before it ends.
  Future<void>? _request;

  @action
  Future<void> getGoals({ bool forceRefresh = false }) async {
    final pending = _request;
    if ( pending != null && !forceRefresh ) {
      return pending;
    }

    if ( isLoaded && !forceRefresh ) {
      return;
    }

    final request = _fetch();
    _request = request;
    try {
      await request;
    } finally {
      if ( identical(_request, request) ) {
        _request = null;
      }
    }
  }

  @action
  Future<void> _fetch() async {
    final response = await _goalUseCase.getGoals();
    _applyGoals(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( goals ) => goals,
    ));
  }

  @action
  void _applyGoals( List<GoalEntity>? values ) {
    if ( values == null ) {
      return;
    }

    goals
      ..clear()
      ..addAll([...values]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));
    loadResult = null;
    isLoaded = true;
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    goals.clear();
    isLoaded = false;
    loadResult = null;
    _request = null;
  }

}
