import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  late MockAnalysisUseCase useCase;

  MonthlySummaryEntity month( String monthKey, { int revenue = 100000 } ) {
    return MonthlySummaryEntity(
      monthKey: monthKey,
      revenue: revenue,
      essentialSpent: 40000,
      nonEssentialSpent: 20000,
      coinAcronym: "BRL",
    );
  }

  final pastMonths = [month("2026-06"), month("2026-07"), month("2026-08"), month("2026-09"), month("2026-10")];

  void stubPastMonths( Either<Failure, List<MonthlySummaryEntity>> response ) {
    when(() => useCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => response);
  }

  setUpAll( () {
    registerFallbackValue(const CategoryTotals());
    registerFallbackValue(<ReleaseEntity>[]);
    registerFallbackValue(const QuoteSnapshot.empty());
  } );

  setUp( () {
    useCase = MockAnalysisUseCase();
    // By default the current month has no investment.
    when(useCase.getCurrentMonthInvestments).thenAnswer((_) async => right(<ReleaseEntity>[]));
    // The analysis shows the 5 most recent past months.
    when(() => useCase.analysisMonthKeys).thenReturn(["2026-06", "2026-07", "2026-08", "2026-09", "2026-10"]);
  } );

  group( 'AnalysisState', () {
    test( 'should compare the states by their props', () {
      // Built at runtime (not const) so the constructors are covered.
      final message = "toast.error.server";

      // Assert
      expect(AnalysisInitialState().props, isEmpty);
      expect(AnalysisLoadingState(), const AnalysisLoadingState());
      expect(AnalysisErrorState(message).props, [message]);
      expect(AnalysisMessageState(message).props, [message]);
      expect(AnalysisMessageState(message), isNot(AnalysisErrorState(message)));
      expect(AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-06").props, [pastMonths, "2026-06", const <ReleaseEntity>[]]);
      expect(AnalysisSuccessState(pastMonths: pastMonths).selectedMonthKey, isNull);
    } );

    test( 'should start in the initial state', () {
      // Assert
      expect(AnalysisCubit(useCase).state, const AnalysisInitialState());
    } );
  } );

  group( 'AnalysisCubit current month', () {
    test( 'should delegate the current month key to the use case', () {
      // Arrange
      when(() => useCase.currentMonthKey).thenReturn("2026-11");

      // Assert
      expect(AnalysisCubit(useCase).currentMonthKey, "2026-11");
    } );

    test( 'should delegate the current month summary to the use case', () {
      // Arrange
      const totals = CategoryTotals(revenue: 500000, essentialSpent: 1000);
      when(() => useCase.currentMonth(totals, coinAcronym: "BRL")).thenReturn(month("2026-11", revenue: 500000));

      // Act
      final result = AnalysisCubit(useCase).currentMonth(totals, coinAcronym: "BRL");

      // Assert
      expect(result, month("2026-11", revenue: 500000));
    } );

    blocTest<AnalysisCubit, AnalysisState>(
      'should pass the investments of the current month and the quotations to the summary',
      build: () {
        when(() => useCase.currentMonth(
          any(),
          coinAcronym: any(named: "coinAcronym"),
          investments: any(named: "investments"),
          quotes: any(named: "quotes"),
        )).thenReturn(month("2026-11"));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: [buildInvestment()]),
      act: ( cubit ) => cubit.currentMonth(const CategoryTotals(), coinAcronym: "BRL", quotes: QuoteSnapshot(rates: [buildRate("USD", "BRL", "5")])),
      verify: ( _ ) => verify(() => useCase.currentMonth(
        const CategoryTotals(),
        coinAcronym: "BRL",
        investments: [buildInvestment()],
        quotes: QuoteSnapshot(rates: [buildRate("USD", "BRL", "5")]),
      )).called(1),
    );
  } );

  group( 'AnalysisCubit.load investments', () {
    blocTest<AnalysisCubit, AnalysisState>(
      'should keep the investments of the current month in the success state',
      build: () {
        stubPastMonths(right(pastMonths));
        when(useCase.getCurrentMonthInvestments).thenAnswer((_) async => right([buildInvestment()]));
        return AnalysisCubit(useCase);
      },
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: [buildInvestment()]),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should show the rest of the analysis without the investments when only they fail and there is no data',
      build: () {
        stubPastMonths(right(pastMonths));
        when(useCase.getCurrentMonthInvestments).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return AnalysisCubit(useCase);
      },
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: null),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should keep the data on screen with a message when only the investments fail in a reload',
      build: () {
        stubPastMonths(right(pastMonths));
        when(useCase.getCurrentMonthInvestments).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: [buildInvestment()]),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisMessageState("toast.error.server"),
        AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: [buildInvestment()]),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should keep the investments when another month is selected',
      build: () => AnalysisCubit(useCase),
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, currentInvestments: [buildInvestment()]),
      act: ( cubit ) => cubit.selectMonth("2026-07"),
      expect: () => [
        AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-07", currentInvestments: [buildInvestment()]),
      ],
    );
  } );

  group( 'AnalysisCubit.load', () {
    blocTest<AnalysisCubit, AnalysisState>(
      'should emit [Loading, Success] with the past months of the user currency',
      build: () {
        stubPastMonths(right(pastMonths));
        return AnalysisCubit(useCase);
      },
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        AnalysisSuccessState(pastMonths: pastMonths),
      ],
      verify: ( _ ) => verify(() => useCase.getPastMonths(coinAcronym: "BRL")).called(1),
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should leave out the oldest complete month kept only for the financial health',
      build: () {
        stubPastMonths(right([month("2026-05"), ...pastMonths]));
        return AnalysisCubit(useCase);
      },
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        AnalysisSuccessState(pastMonths: pastMonths),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should emit [Loading, Error] when there is no data yet',
      build: () {
        stubPastMonths(left(ServerFailure("toast.error.server")));
        return AnalysisCubit(useCase);
      },
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        const AnalysisErrorState("toast.error.server"),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should load again from the error state',
      build: () {
        stubPastMonths(right(pastMonths));
        return AnalysisCubit(useCase);
      },
      seed: () => const AnalysisErrorState("toast.error.server"),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisLoadingState(),
        AnalysisSuccessState(pastMonths: pastMonths),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should keep the data on screen (no loading) when reloading',
      build: () {
        stubPastMonths(right([month("2026-10", revenue: 1)]));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        AnalysisSuccessState(pastMonths: [month("2026-10", revenue: 1)]),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should emit [Message, previous Success] when a reload fails while data is shown',
      build: () {
        stubPastMonths(left(ServerFailure("toast.error.server")));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-08"),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        const AnalysisMessageState("toast.error.server"),
        AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-08"),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should keep the selected month across a reload when it is still in the window',
      build: () {
        stubPastMonths(right([...pastMonths.take(4), month("2026-10", revenue: 7)]));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-08"),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        AnalysisSuccessState(pastMonths: [...pastMonths.take(4), month("2026-10", revenue: 7)], selectedMonthKey: "2026-08"),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should go back to the current month when the selected month left the window',
      build: () {
        // The month turned: the window moved one month ahead.
        when(() => useCase.analysisMonthKeys).thenReturn(["2026-07", "2026-08", "2026-09", "2026-10", "2026-11"]);
        stubPastMonths(right([month("2026-07"), month("2026-08"), month("2026-09"), month("2026-10"), month("2026-11")]));
        return AnalysisCubit(useCase);
      },
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-06"),
      act: ( cubit ) => cubit.load(coinAcronym: "BRL"),
      expect: () => [
        AnalysisSuccessState(pastMonths: [month("2026-07"), month("2026-08"), month("2026-09"), month("2026-10"), month("2026-11")]),
      ],
    );

    test( 'should ignore an older response that arrives after a newer load', () async {
      // Arrange
      final first = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      final second = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      final responses = [first, second];
      when(() => useCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) => responses.removeAt(0).future);
      final cubit = AnalysisCubit(useCase);
      addTearDown(cubit.close);
      final states = <AnalysisState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      // Act
      final oldLoad = cubit.load(coinAcronym: "USD");
      final newLoad = cubit.load(coinAcronym: "BRL");
      second.complete(right(pastMonths));
      await newLoad;
      first.complete(left(ServerFailure("toast.error.server")));
      await oldLoad;

      // Assert
      expect(cubit.state, AnalysisSuccessState(pastMonths: pastMonths));
      expect(states.whereType<AnalysisErrorState>(), isEmpty);
    } );

    test( 'should not emit after being closed', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      when(() => useCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) => completer.future);
      final cubit = AnalysisCubit(useCase);

      // Act
      final load = cubit.load(coinAcronym: "BRL");
      await cubit.close();
      completer.complete(right(pastMonths));
      await load;

      // Assert
      expect(cubit.state, const AnalysisLoadingState());
    } );
  } );

  group( 'AnalysisCubit.selectMonth', () {
    blocTest<AnalysisCubit, AnalysisState>(
      'should select a past month',
      build: () => AnalysisCubit(useCase),
      seed: () => AnalysisSuccessState(pastMonths: pastMonths),
      act: ( cubit ) => cubit.selectMonth("2026-07"),
      expect: () => [
        AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-07"),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should go back to the current month when the current month key is selected',
      build: () => AnalysisCubit(useCase),
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-07"),
      act: ( cubit ) => cubit.selectMonth("2026-11"),
      expect: () => [
        AnalysisSuccessState(pastMonths: pastMonths),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should show the current month for an unknown month or null',
      build: () => AnalysisCubit(useCase),
      seed: () => AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-07"),
      act: ( cubit ) {
        cubit.selectMonth("1999-01");
        cubit.selectMonth("2026-08");
        cubit.selectMonth(null);
      },
      expect: () => [
        AnalysisSuccessState(pastMonths: pastMonths),
        AnalysisSuccessState(pastMonths: pastMonths, selectedMonthKey: "2026-08"),
        AnalysisSuccessState(pastMonths: pastMonths),
      ],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should do nothing when the months are not loaded',
      build: () => AnalysisCubit(useCase),
      seed: () => const AnalysisErrorState("toast.error.server"),
      act: ( cubit ) => cubit.selectMonth("2026-07"),
      expect: () => <AnalysisState>[],
    );

    blocTest<AnalysisCubit, AnalysisState>(
      'should do nothing while loading',
      build: () => AnalysisCubit(useCase),
      seed: () => const AnalysisLoadingState(),
      act: ( cubit ) => cubit.selectMonth("2026-07"),
      expect: () => <AnalysisState>[],
    );
  } );
}
