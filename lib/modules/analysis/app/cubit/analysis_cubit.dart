import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';

part 'analysis_state.dart';

/// Past months of the analysis and the month selected in the distribution. The current month is
/// not kept here: it comes from the categories already loaded (`CategoryMobx`), through [currentMonth].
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

  MonthlySummaryEntity currentMonth( CategoryTotals totals, { required String coinAcronym }) {
    return _analysisUseCase.currentMonth(totals, coinAcronym: coinAcronym);
  }

  /// Loads the past months (from the local cache when available). Also used by pull to refresh and
  /// retry: the cache is never discarded here, past months do not change without a new release.
  /// While data is shown, a reload keeps it on screen and a failure is only a message.
  Future<void> load({ required String coinAcronym }) async {
    final request = ++_request;
    final current = state;
    final previous = ( current is AnalysisSuccessState ) ? current : null;
    final selected = previous?.selectedMonthKey;
    if ( previous == null ) {
      emit(const AnalysisLoadingState());
    }

    final response = await _analysisUseCase.getPastMonths(coinAcronym: coinAcronym);
    if ( request != _request ) {
      return;
    }

    response.fold(
      ( failure ) {
        if ( previous == null ) {
          return emit(AnalysisErrorState(failure.message));
        }

        emit(AnalysisMessageState(failure.message));
        emit(previous);
      },
      ( pastMonths ) => emit(AnalysisSuccessState(
        pastMonths: pastMonths,
        selectedMonthKey: pastMonths.any((month) => month.monthKey == selected) ? selected : null,
      )),
    );
  }

  /// Month shown in the distribution; null (or the current month key) shows the current month.
  void selectMonth( String? monthKey ) {
    final current = state;
    if ( current is! AnalysisSuccessState ) {
      return;
    }

    final isPastMonth = current.pastMonths.any((month) => month.monthKey == monthKey);
    emit(AnalysisSuccessState(pastMonths: current.pastMonths, selectedMonthKey: isPastMonth ? monthKey : null));
  }
}
