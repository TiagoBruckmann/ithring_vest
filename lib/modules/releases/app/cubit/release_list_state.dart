part of 'release_list_cubit.dart';

abstract class ReleaseListState extends Equatable {
  const ReleaseListState();

  @override
  List<Object?> get props => [];
}

class ReleaseListInitialState extends ReleaseListState {
  const ReleaseListInitialState();
}

/// States of a month being shown: the month selector reads [month] and [isCurrentMonth].
abstract class ReleaseListMonthState extends ReleaseListState {
  /// First day of the budget month (local).
  final DateTime month;

  /// The current month is the last one: there is no "next month".
  final bool isCurrentMonth;
  const ReleaseListMonthState({ required this.month, required this.isCurrentMonth });

  @override
  List<Object?> get props => [month, isCurrentMonth];
}

class ReleaseListLoadingState extends ReleaseListMonthState {
  const ReleaseListLoadingState({ required super.month, required super.isCurrentMonth });
}

class ReleaseListSuccessState extends ReleaseListMonthState {
  /// Releases loaded so far, most recent first.
  final List<ReleaseEntity> releases;

  /// The last page was full: there may be more releases to load.
  final bool hasMore;
  final bool isLoadingMore;

  /// The next page failed: it is loaded again only when the user asks ([ReleaseListCubit.retryLoadMore]),
  /// never automatically (the end of the list would keep asking it in a loop).
  final bool loadMoreFailed;
  const ReleaseListSuccessState({
    required super.month,
    required super.isCurrentMonth,
    required this.releases,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  ReleaseListSuccessState copyWith({ List<ReleaseEntity>? releases, bool? hasMore, bool? isLoadingMore, bool? loadMoreFailed }) {
    return ReleaseListSuccessState(
      month: month,
      isCurrentMonth: isCurrentMonth,
      releases: releases ?? this.releases,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [month, isCurrentMonth, releases, hasMore, isLoadingMore, loadMoreFailed];
}

/// The first page of the month could not be loaded.
class ReleaseListErrorState extends ReleaseListMonthState {
  final String message;
  const ReleaseListErrorState({ required super.month, required super.isCurrentMonth, required this.message });

  @override
  List<Object?> get props => [month, isCurrentMonth, message];
}

/// One-off message (a next page that could not be loaded), shown as a toast by the page.
class ReleaseListMessageState extends ReleaseListState {
  final String message;
  const ReleaseListMessageState( this.message );

  @override
  List<Object?> get props => [message];
}
