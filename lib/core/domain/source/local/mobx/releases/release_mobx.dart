import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:mobx/mobx.dart';

part 'release_mobx.g.dart';

/// Most recent releases of the month ("last transactions" of the dashboard).
@lazySingleton
class ReleaseMobx extends _ReleaseMobx with _$ReleaseMobx {
  ReleaseMobx( super.releaseUseCase );
}

abstract class _ReleaseMobx with Store {

  final ReleaseUseCase _releaseUseCase;

  _ReleaseMobx( this._releaseUseCase );

  ObservableList<ReleaseEntity> lastReleases = ObservableList();

  @observable
  bool isLoaded = false;

  /// Failure while loading the list, shown by the dashboard.
  @observable
  StoreResult? loadResult;

  @action
  Future<void> getLastReleases({ bool forceRefresh = false }) async {
    if ( isLoaded && !forceRefresh ) {
      return;
    }

    // A new attempt clears the previous failure, so the dashboard shows the loading state again.
    loadResult = null;
    final response = await _releaseUseCase.getLastReleases();
    _applyReleases(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( releases ) => releases,
    ));
  }

  @action
  void _applyReleases( List<ReleaseEntity>? releases ) {
    if ( releases == null ) {
      return;
    }

    lastReleases
      ..clear()
      ..addAll(releases);
    isLoaded = true;
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    lastReleases.clear();
    isLoaded = false;
    loadResult = null;
  }

}
