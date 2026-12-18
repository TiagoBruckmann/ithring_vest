part of 'goal_form_cubit.dart';

abstract class GoalFormState extends Equatable {
  const GoalFormState();

  @override
  List<Object?> get props => [];
}

class GoalFormInitialState extends GoalFormState {
  const GoalFormInitialState();
}

/// Form ready to be filled. The money controllers are recreated when the account changes,
/// because the mask (symbol, separators and decimal places) belongs to its currency.
class GoalFormReadyState extends GoalFormState {
  final List<AccountEntity> accounts;
  final AccountEntity? account;
  final GoalImportanceEnum importance;

  /// Local day of the deadline; null without a deadline.
  final DateTime? deadline;
  final MoneyMaskedTextController targetController;
  final MoneyMaskedTextController contributionController;
  final bool isUpdating;
  final bool isSaving;

  const GoalFormReadyState({
    required this.accounts,
    required this.importance,
    required this.targetController,
    required this.contributionController,
    this.account,
    this.deadline,
    this.isUpdating = false,
    this.isSaving = false,
  });

  GoalFormReadyState copyWith({
    AccountEntity? account,
    GoalImportanceEnum? importance,
    DateTime? deadline,
    bool clearDeadline = false,
    MoneyMaskedTextController? targetController,
    MoneyMaskedTextController? contributionController,
    bool? isSaving,
  }) {
    return GoalFormReadyState(
      accounts: accounts,
      account: account ?? this.account,
      importance: importance ?? this.importance,
      deadline: clearDeadline ? null : ( deadline ?? this.deadline ),
      targetController: targetController ?? this.targetController,
      contributionController: contributionController ?? this.contributionController,
      isUpdating: isUpdating,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [accounts, account, importance, deadline, targetController, contributionController, isUpdating, isSaving];
}

/// Goal saved or deleted: the page refreshes the list and closes.
class GoalFormSuccessState extends GoalFormState {
  final String message;
  const GoalFormSuccessState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot error shown by the page listener. The cubit emits the form state right after it.
class GoalFormErrorState extends GoalFormState {
  final String message;
  final int id;
  const GoalFormErrorState({ required this.message, required this.id });

  @override
  List<Object?> get props => [message, id];
}
