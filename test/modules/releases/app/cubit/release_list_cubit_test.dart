import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_list_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixed_clock.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockReleaseUseCase useCase;

  // releaseNow is 15/11/2026.
  final november = DateTime(2026, 11);
  final october = DateTime(2026, 10);

  /// A full page (15 releases), so there may be more.
  List<ReleaseEntity> fullPage( String prefix ) => [
    for ( int i = 0; i < 15; i++ ) buildRelease(id: "$prefix$i"),
  ];

  setUpAll( () {
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(buildRelease());
  } );

  setUp( () {
    useCase = MockReleaseUseCase();
  } );

  ReleaseListCubit build() => ReleaseListCubit(useCase, FixedClock(releaseNow));

  void stubPage( DateTime month, List<ReleaseEntity> releases, { ReleaseEntity? after } ) {
    when(() => useCase.getMonthReleases(month, after: after)).thenAnswer((_) async => right(releases));
  }

  group( 'ReleaseListState', () {
    test( 'should have no props in the initial state', () {
      // Act / Assert
      expect(const ReleaseListInitialState().props, isEmpty);
      expect(ReleaseListCubit(useCase, FixedClock(releaseNow)).state, const ReleaseListInitialState());
    } );
  } );

  group( 'ReleaseListCubit.load', () {
    blocTest<ReleaseListCubit, ReleaseListState>(
      'should load the first page of the current month',
      build: () {
        stubPage(november, fullPage("a"));
        return build();
      },
      act: ( cubit ) => cubit.load(),
      expect: () => [
        ReleaseListLoadingState(month: november, isCurrentMonth: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: fullPage("a"), hasMore: true),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should know there is nothing more when the first page is not full',
      build: () {
        stubPage(november, [buildRelease()]);
        return build();
      },
      act: ( cubit ) => cubit.load(),
      skip: 1,
      expect: () => [
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: [buildRelease()], hasMore: false),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should emit the error of the month when the first page fails',
      build: () {
        when(() => useCase.getMonthReleases(november)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return build();
      },
      act: ( cubit ) => cubit.load(),
      skip: 1,
      expect: () => [
        ReleaseListErrorState(month: november, isCurrentMonth: true, message: "toast.error.server"),
      ],
    );
  } );

  group( 'ReleaseListCubit.loadMore', () {
    blocTest<ReleaseListCubit, ReleaseListState>(
      'should append the next page, after the last release loaded',
      build: () {
        stubPage(november, fullPage("a"));
        stubPage(november, [buildRelease(id: "b0")], after: fullPage("a").last);
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.loadMore();
      },
      skip: 2,
      expect: () => [
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: fullPage("a"), hasMore: true, isLoadingMore: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: [...fullPage("a"), buildRelease(id: "b0")], hasMore: false),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should keep the list and show a message when the next page fails',
      build: () {
        stubPage(november, fullPage("a"));
        when(() => useCase.getMonthReleases(november, after: fullPage("a").last)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.loadMore();
      },
      skip: 3,
      expect: () => [
        const ReleaseListMessageState("toast.error.server"),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: fullPage("a"), hasMore: true, loadMoreFailed: true),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should not ask the failed page again automatically, only on retry',
      build: () {
        stubPage(november, fullPage("a"));
        when(() => useCase.getMonthReleases(november, after: fullPage("a").last)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.loadMore();
        await cubit.loadMore();
        stubPage(november, [buildRelease(id: "b0")], after: fullPage("a").last);
        await cubit.retryLoadMore();
      },
      skip: 5,
      expect: () => [
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: fullPage("a"), hasMore: true, isLoadingMore: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: [...fullPage("a"), buildRelease(id: "b0")], hasMore: false),
      ],
      verify: ( _ ) => verify(() => useCase.getMonthReleases(november, after: fullPage("a").last)).called(2),
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should ignore the retry before the first page',
      build: build,
      act: ( cubit ) => cubit.retryLoadMore(),
      expect: () => <ReleaseListState>[],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should do nothing when there is no more page, while loading or before the first page',
      build: () {
        stubPage(november, [buildRelease()]);
        return build();
      },
      act: ( cubit ) async {
        await cubit.loadMore();
        await cubit.load();
        await cubit.loadMore();
      },
      expect: () => [
        ReleaseListLoadingState(month: november, isCurrentMonth: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: [buildRelease()], hasMore: false),
      ],
      verify: ( _ ) => verify(() => useCase.getMonthReleases(any(), after: any(named: "after"))).called(1),
    );

    test( 'should ask a single next page while one is loading', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<ReleaseEntity>>>();
      stubPage(november, fullPage("a"));
      when(() => useCase.getMonthReleases(november, after: fullPage("a").last)).thenAnswer((_) => completer.future);
      final cubit = build();
      await cubit.load();

      // Act
      final first = cubit.loadMore();
      await cubit.loadMore();
      completer.complete(right(const []));
      await first;

      // Assert
      verify(() => useCase.getMonthReleases(november, after: fullPage("a").last)).called(1);
      expect((cubit.state as ReleaseListSuccessState).hasMore, isFalse);
      await cubit.close();
    } );
  } );

  group( 'ReleaseListCubit months', () {
    blocTest<ReleaseListCubit, ReleaseListState>(
      'should go to the previous month and back to the current one',
      build: () {
        stubPage(november, const []);
        stubPage(october, [buildRelease()]);
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.previousMonth();
        await cubit.nextMonth();
      },
      skip: 2,
      expect: () => [
        ReleaseListLoadingState(month: october, isCurrentMonth: false),
        ReleaseListSuccessState(month: october, isCurrentMonth: false, releases: [buildRelease()], hasMore: false),
        ReleaseListLoadingState(month: november, isCurrentMonth: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: const [], hasMore: false),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should cross the year when going back from January',
      build: () {
        when(() => useCase.getMonthReleases(any())).thenAnswer((_) async => right(const []));
        return ReleaseListCubit(useCase, FixedClock(DateTime(2027, 1, 10)));
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.previousMonth();
      },
      skip: 2,
      expect: () => [
        ReleaseListLoadingState(month: DateTime(2026, 12), isCurrentMonth: false),
        ReleaseListSuccessState(month: DateTime(2026, 12), isCurrentMonth: false, releases: const [], hasMore: false),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should not go after the current month',
      build: () {
        stubPage(november, const []);
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.nextMonth();
      },
      skip: 2,
      expect: () => <ReleaseListState>[],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should reload the first page of the month shown',
      build: () {
        stubPage(october, [buildRelease()]);
        stubPage(november, const []);
        return build();
      },
      act: ( cubit ) async {
        await cubit.load();
        await cubit.previousMonth();
        await cubit.refresh();
      },
      skip: 4,
      expect: () => [
        ReleaseListLoadingState(month: october, isCurrentMonth: false),
        ReleaseListSuccessState(month: october, isCurrentMonth: false, releases: [buildRelease()], hasMore: false),
      ],
    );

    blocTest<ReleaseListCubit, ReleaseListState>(
      'should open the current month when refreshed before the first load',
      build: () {
        stubPage(november, const []);
        return build();
      },
      act: ( cubit ) => cubit.refresh(),
      expect: () => [
        ReleaseListLoadingState(month: november, isCurrentMonth: true),
        ReleaseListSuccessState(month: november, isCurrentMonth: true, releases: const [], hasMore: false),
      ],
    );

    test( 'should ignore the response of a month that is no longer shown', () async {
      // Arrange
      final novemberPage = Completer<Either<Failure, List<ReleaseEntity>>>();
      when(() => useCase.getMonthReleases(november)).thenAnswer((_) => novemberPage.future);
      stubPage(october, [buildRelease()]);
      final cubit = build();

      // Act
      final loading = cubit.load();
      await cubit.previousMonth();
      novemberPage.complete(right(fullPage("a")));
      await loading;

      // Assert
      expect(cubit.state, ReleaseListSuccessState(month: october, isCurrentMonth: false, releases: [buildRelease()], hasMore: false));
      await cubit.close();
    } );

    test( 'should ignore a next page that arrives after the month changed', () async {
      // Arrange
      final nextPage = Completer<Either<Failure, List<ReleaseEntity>>>();
      stubPage(november, fullPage("a"));
      when(() => useCase.getMonthReleases(november, after: fullPage("a").last)).thenAnswer((_) => nextPage.future);
      stubPage(october, const []);
      final cubit = build();
      await cubit.load();

      // Act
      final loadingMore = cubit.loadMore();
      await cubit.previousMonth();
      nextPage.complete(right([buildRelease(id: "late")]));
      await loadingMore;

      // Assert
      expect(cubit.state, ReleaseListSuccessState(month: october, isCurrentMonth: false, releases: const [], hasMore: false));
      await cubit.close();
    } );

    test( 'should not emit after closed', () async {
      // Arrange
      final page = Completer<Either<Failure, List<ReleaseEntity>>>();
      when(() => useCase.getMonthReleases(november)).thenAnswer((_) => page.future);
      final cubit = build();

      // Act
      final loading = cubit.load();
      await cubit.close();
      page.complete(right(const []));
      await loading;

      // Assert
      expect(cubit.state, ReleaseListLoadingState(month: november, isCurrentMonth: true));
    } );
  } );
}
