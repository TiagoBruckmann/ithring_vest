import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';

part 'release_list_state.dart';

/// Releases of a budget month, most recent first, loaded one page at a time (infinite scroll).
@injectable
class ReleaseListCubit extends Cubit<ReleaseListState> {
  final ReleaseUseCase _releaseUseCase;
  final AppClock _clock;
  ReleaseListCubit( this._releaseUseCase, this._clock ) : super(const ReleaseListInitialState());

  /// Incremented on every month load: a response of a month that is no longer shown is ignored.
  int _request = 0;

  @override
  void emit( ReleaseListState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  DateTime get _currentMonth {
    final now = _clock.now();
    return DateTime(now.year, now.month);
  }

  DateTime get _month {
    final current = state;
    return ( current is ReleaseListMonthState ) ? current.month : _currentMonth;
  }

  /// Opens the current month.
  Future<void> load() => _loadMonth(_currentMonth);

  /// Reloads the first page of the month shown (pull to refresh and retry).
  Future<void> refresh() => _loadMonth(_month);

  Future<void> previousMonth() => _loadMonth(DateTime(_month.year, _month.month - 1));

  /// There are no releases after the current month (future dates are not allowed).
  Future<void> nextMonth() async {
    final next = DateTime(_month.year, _month.month + 1);
    if ( next.isAfter(_currentMonth) ) {
      return;
    }

    return _loadMonth(next);
  }

  /// Loads the next page of the month (end of the list), when there is one, no other page is
  /// loading and the last attempt did not fail.
  Future<void> loadMore() async {
    final current = state;
    if ( current is! ReleaseListSuccessState || current.loadMoreFailed ) {
      return;
    }

    return _loadNextPage(current);
  }

  /// Loads again the next page that failed (retry button at the end of the list).
  Future<void> retryLoadMore() async {
    final current = state;
    if ( current is! ReleaseListSuccessState ) {
      return;
    }

    return _loadNextPage(current.copyWith(loadMoreFailed: false));
  }

  Future<void> _loadNextPage( ReleaseListSuccessState current ) async {
    if ( !current.hasMore || current.isLoadingMore ) {
      return;
    }

    final request = _request;
    emit(current.copyWith(isLoadingMore: true));

    final response = await _releaseUseCase.getMonthReleases(current.month, after: current.releases.last);
    if ( request != _request ) {
      return;
    }

    response.fold(
      ( failure ) {
        emit(ReleaseListMessageState(failure.message));
        emit(current.copyWith(isLoadingMore: false, loadMoreFailed: true));
      },
      ( page ) => emit(current.copyWith(
        releases: [...current.releases, ...page],
        hasMore: page.length == ReleaseUseCase.pageSize,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _loadMonth( DateTime month ) async {
    final request = ++_request;
    final isCurrentMonth = month == _currentMonth;
    emit(ReleaseListLoadingState(month: month, isCurrentMonth: isCurrentMonth));

    final response = await _releaseUseCase.getMonthReleases(month);
    if ( request != _request ) {
      return;
    }

    response.fold(
      ( failure ) => emit(ReleaseListErrorState(month: month, isCurrentMonth: isCurrentMonth, message: failure.message)),
      ( releases ) => emit(ReleaseListSuccessState(
        month: month,
        isCurrentMonth: isCurrentMonth,
        releases: releases,
        hasMore: releases.length == ReleaseUseCase.pageSize,
      )),
    );
  }
}
