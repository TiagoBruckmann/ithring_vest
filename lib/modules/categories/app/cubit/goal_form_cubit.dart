import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/session.dart';

part 'goal_form_state.dart';

/// Creates or edits a financial goal. The linked account (and so the currency) is fixed after the
/// creation.
@injectable
class GoalFormCubit extends Cubit<GoalFormState> {
  final GoalUseCase _goalUseCase;
  GoalFormCubit( this._goalUseCase ) : super(const GoalFormInitialState());

  final TextEditingController nameController = TextEditingController();

  /// Controllers replaced by an account change (the mask belongs to the currency); disposed only
  /// when the cubit closes, because the field may still hold them until the next frame.
  final List<MoneyMaskedTextController> _controllers = [];

  GoalEntity? _goal;
  int _errorId = 0;

  @override
  void emit( GoalFormState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// [goal] null creates a new one; [accounts] are the active accounts that can be linked.
  void load({ required List<AccountEntity> accounts, GoalEntity? goal }) {
    _goal = goal;

    if ( goal != null ) {
      nameController.text = goal.name;
      final account = accounts.where((item) => item.id == goal.accountId).firstOrNull;
      return emit(GoalFormReadyState(
        accounts: accounts,
        account: account,
        importance: goal.importance,
        deadline: goal.deadline?.toLocal(),
        targetController: _moneyController(goal.coinSymbol, goal.thousandSeparator, goal.decimalSeparator, goal.decimalPlaces, goal.targetAmount),
        contributionController: _moneyController(goal.coinSymbol, goal.thousandSeparator, goal.decimalSeparator, goal.decimalPlaces, goal.monthlyContribution),
        isUpdating: true,
      ));
    }

    final account = accounts.firstOrNull;
    emit(GoalFormReadyState(
      accounts: accounts,
      account: account,
      importance: GoalImportanceEnum.medium,
      targetController: _accountController(account, 0),
      contributionController: _accountController(account, 0),
    ));
  }

  /// The account of an existing goal cannot be changed (its currency is the goal currency).
  void selectAccount( AccountEntity account ) {
    final current = state;
    if ( current is! GoalFormReadyState || current.isUpdating ) {
      return;
    }

    emit(current.copyWith(
      account: account,
      targetController: _accountController(account, _valueOf(current.targetController, current.account)),
      contributionController: _accountController(account, _valueOf(current.contributionController, current.account)),
    ));
  }

  void selectImportance( GoalImportanceEnum importance ) {
    final current = state;
    if ( current is GoalFormReadyState ) {
      emit(current.copyWith(importance: importance));
    }
  }

  /// [deadline] null removes the deadline.
  void selectDeadline( DateTime? deadline ) {
    final current = state;
    if ( current is GoalFormReadyState ) {
      emit(current.copyWith(deadline: deadline, clearDeadline: deadline == null));
    }
  }

  /// i18n key of the problem with the name, or null when it is valid.
  String? validateName( String value ) {
    final name = value.trim();
    if ( name.length < GoalUseCase.nameMinLength || name.length > GoalUseCase.nameMaxLength ) {
      return "validations.invalid.goal_name";
    }

    return null;
  }

  /// The form must be validated by the UI before calling this method.
  Future<void> save() async {
    final current = state;
    final account = current is GoalFormReadyState ? current.account : null;
    if ( current is! GoalFormReadyState || current.isSaving || account == null ) {
      return;
    }

    emit(current.copyWith(isSaving: true));

    final target = _valueOf(current.targetController, account);
    final contribution = _valueOf(current.contributionController, account);
    final deadline = current.deadline;
    final utcDeadline = ( deadline == null ) ? null : DateTime(deadline.year, deadline.month, deadline.day).toUtc();

    final goal = _goal;
    if ( goal != null ) {
      final response = await _goalUseCase.updateGoal(goal.copyWith(
        name: nameController.text,
        targetAmount: target,
        monthlyContribution: contribution,
        importance: current.importance,
        deadline: utcDeadline,
        clearDeadline: utcDeadline == null,
      ));
      return response.fold(
        ( failure ) => _fail(failure.message, current),
        ( _ ) => emit(const GoalFormSuccessState("toast.success.goal_updated")),
      );
    }

    final newGoal = GoalEntity(
      id: "",
      name: nameController.text,
      accountId: account.id,
      targetAmount: target,
      monthlyContribution: contribution,
      importance: current.importance,
      deadline: utcDeadline,
      coinAcronym: account.coinAcronym ?? "",
      coinSymbol: account.coinSymbol ?? "",
      thousandSeparator: account.thousandSeparator ?? "",
      decimalSeparator: account.decimalSeparator ?? "",
      decimalPlaces: account.decimalPlaces,
    );

    final response = await _goalUseCase.createGoal(newGoal, activeAccountIds: current.accounts.map((item) => item.id));
    response.fold(
      ( failure ) => _fail(failure.message, current),
      ( _ ) => emit(const GoalFormSuccessState("toast.success.goal_created")),
    );
  }

  Future<void> delete() async {
    final current = state;
    final goal = _goal;
    if ( current is! GoalFormReadyState || goal == null || current.isSaving ) {
      return;
    }

    emit(current.copyWith(isSaving: true));

    final response = await _goalUseCase.deleteGoal(goal);
    response.fold(
      ( failure ) => _fail(failure.message, current),
      ( _ ) => emit(const GoalFormSuccessState("toast.success.goal_deleted")),
    );
  }

  /// Shows [message] (see [GoalFormErrorState]) and goes back to the form.
  void _fail( String message, GoalFormReadyState form ) {
    emit(GoalFormErrorState(message: message, id: _errorId++));
    emit(form.copyWith(isSaving: false));
  }

  int _valueOf( MoneyMaskedTextController controller, AccountEntity? account ) {
    return Session.coinFormatter.maskToInt(
      controller.text,
      thousandSeparator: account?.thousandSeparator,
      decimalSeparator: account?.decimalSeparator,
    );
  }

  MoneyMaskedTextController _accountController( AccountEntity? account, int value ) {
    return _moneyController(account?.coinSymbol ?? "", account?.thousandSeparator ?? ".", account?.decimalSeparator ?? ",", account?.decimalPlaces ?? 2, value);
  }

  MoneyMaskedTextController _moneyController( String symbol, String thousandSeparator, String decimalSeparator, int decimalPlaces, int value ) {
    final controller = Session.fieldsFormatter.moneyController(
      Session.coinFormatter.intToDouble(value),
      leftSymbol: symbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      precision: decimalPlaces,
    );
    _controllers.add(controller);
    return controller;
  }

  @override
  Future<void> close() {
    nameController.dispose();
    for ( final controller in _controllers ) {
      controller.dispose();
    }

    return super.close();
  }
}
