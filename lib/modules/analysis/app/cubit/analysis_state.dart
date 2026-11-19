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
  const AnalysisSuccessState({ required this.pastMonths, this.selectedMonthKey });

  @override
  List<Object?> get props => [pastMonths, selectedMonthKey];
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
