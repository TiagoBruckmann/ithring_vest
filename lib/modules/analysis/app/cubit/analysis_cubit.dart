import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';

part 'analysis_state.dart';

/// Past months of the analysis, the investments of the current month and the month selected in
/// the distribution. The categories of the current month are not kept here: they come from the
/// ones already loaded (`CategoryMobx`), through [currentMonth].
@injectable
class AnalysisCubit extends Cubit<AnalysisState> {
  final AnalysisUseCase _analysisUseCase;
  AnalysisCubit( this._analysisUseCase ) : super(const AnalysisInitialState());

  /// Incremented on every load: an older response is ignored.
  int _request = 0;

  @override
  void emit( AnalysisState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  String get currentMonthKey => _analysisUseCase.currentMonthKey;

  /// Current month from its categories [totals] and the investments loaded by [load], converted by
  /// the quotations of the moment ([quotes]).
  MonthlySummaryEntity currentMonth( CategoryTotals totals, { required String coinAcronym, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    final current = state;
    return _analysisUseCase.currentMonth(
      totals,
      coinAcronym: coinAcronym,
      investments: ( current is AnalysisSuccessState ) ? current.currentInvestments : const [],
      quotes: quotes,
    );
  }

  /// Loads the past months (from the local cache when available) and the investments of the
  /// current month. Also used by pull to refresh and retry: the cache is never discarded here,
  /// past months do not change without a new release. While data is shown, a reload keeps it on
  /// screen and a failure is only a message. On the first load, a failure only of the investments
  /// does not hide the rest of the analysis.
  Future<void> load({ required String coinAcronym }) async {
    final request = ++_request;
    final current = state;
    final previous = ( current is AnalysisSuccessState ) ? current : null;
    final selected = previous?.selectedMonthKey;
    if ( previous == null ) {
      emit(const AnalysisLoadingState());
    }

    final ( pastResponse, investmentsResponse ) = await (
      _analysisUseCase.getPastMonths(coinAcronym: coinAcronym),
      _analysisUseCase.getCurrentMonthInvestments(),
    ).wait;
    if ( request != _request ) {
      return;
    }

    final pastFailure = pastResponse.getLeft().toNullable();
    if ( previous == null && pastFailure != null ) {
      return emit(AnalysisErrorState(pastFailure.message));
    }

    final failure = pastFailure ?? investmentsResponse.getLeft().toNullable();
    if ( previous != null && failure != null ) {
      emit(AnalysisMessageState(failure.message));
      return emit(previous);
    }

    // The cache keeps one more month than the analysis shows (used by the financial health).
    final shownKeys = _analysisUseCase.analysisMonthKeys;
    final pastMonths = pastResponse.getOrElse(( _ ) => const []).where((month) => shownKeys.contains(month.monthKey)).toList();
    emit(AnalysisSuccessState(
      pastMonths: pastMonths,
      selectedMonthKey: pastMonths.any((month) => month.monthKey == selected) ? selected : null,
      currentInvestments: investmentsResponse.toNullable(),
    ));
  }

  /// Month shown in the distribution; null (or the current month key) shows the current month.
  void selectMonth( String? monthKey ) {
    final current = state;
    if ( current is! AnalysisSuccessState ) {
      return;
    }

    final isPastMonth = current.pastMonths.any((month) => month.monthKey == monthKey);
    emit(AnalysisSuccessState(
      pastMonths: current.pastMonths,
      selectedMonthKey: isPastMonth ? monthKey : null,
      currentInvestments: current.currentInvestments,
    ));
  }
}
