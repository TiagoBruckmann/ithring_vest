part of 'analysis_cubit.dart';

abstract class AnalysisState extends Equatable {
  const AnalysisState();

  @override
  List<Object?> get props => [];
}

class AnalysisInitialState extends AnalysisState {
  const AnalysisInitialState();
}

class AnalysisLoadingState extends AnalysisState {
  const AnalysisLoadingState();
}

class AnalysisSuccessState extends AnalysisState {
  /// Months before the current one, oldest first.
  final List<MonthlySummaryEntity> pastMonths;

  /// Past month shown in the distribution; null shows the current month.
  final String? selectedMonthKey;

  /// Investment releases of the current month, converted when shown (quotation of the moment).
  /// Null when they could not be loaded.
  final List<ReleaseEntity>? currentInvestments;
  const AnalysisSuccessState({ required this.pastMonths, this.selectedMonthKey, this.currentInvestments = const [] });

  @override
  List<Object?> get props => [pastMonths, selectedMonthKey, currentInvestments];
}

/// One-off message (a reload that failed while data was shown), shown as a toast by the page.
class AnalysisMessageState extends AnalysisState {
  final String message;
  const AnalysisMessageState( this.message );

  @override
  List<Object?> get props => [message];
}

class AnalysisErrorState extends AnalysisState {
  final String message;
  const AnalysisErrorState( this.message );

  @override
  List<Object?> get props => [message];
}
