part of 'financial_strategy_cubit.dart';

abstract class FinancialStrategyState extends Equatable {
  const FinancialStrategyState();

  @override
  List<Object?> get props => [];
}

class FinancialStrategyInitialState extends FinancialStrategyState {
  const FinancialStrategyInitialState();
}

/// Strategy being edited. It is saved only when the three groups add up to 100%.
class FinancialStrategyReadyState extends FinancialStrategyState {
  final UserFinancialBalanceEntity balance;
  final bool isSaving;
  const FinancialStrategyReadyState({ required this.balance, this.isSaving = false });

  bool get canSave => balance.isValid && !isSaving;

  FinancialStrategyReadyState copyWith({ UserFinancialBalanceEntity? balance, bool? isSaving }) {
    return FinancialStrategyReadyState(
      balance: balance ?? this.balance,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [balance.essentialExpenses, balance.nonEssentialExpenses, balance.investments, isSaving];
}

/// Strategy saved: the page shows [message] and closes.
class FinancialStrategySuccessState extends FinancialStrategyState {
  final String message;
  const FinancialStrategySuccessState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot error shown by the page listener. The cubit emits the form state right after it.
class FinancialStrategyErrorState extends FinancialStrategyState {
  final String message;
  final int id;
  const FinancialStrategyErrorState({ required this.message, required this.id });

  @override
  List<Object?> get props => [message, id];
}
