import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';

part 'financial_strategy_state.dart';

/// Edits the user's financial strategy: the share of the revenue planned for the essential and
/// non-essential expenses and for the investments.
@injectable
class FinancialStrategyCubit extends Cubit<FinancialStrategyState> {
  final UserUseCase _userUseCase;
  final UserMobx _userMobx;
  FinancialStrategyCubit( this._userUseCase, this._userMobx ) : super(const FinancialStrategyInitialState());

  int _errorId = 0;

  @override
  void emit( FinancialStrategyState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// Starts from the strategy of the signed in user.
  void load() {
    emit(FinancialStrategyReadyState(balance: _userMobx.user.financialBalance));
  }

  void setEssential( int value ) => _update(( balance ) => balance.copyWith(essentialExpenses: value));

  void setNonEssential( int value ) => _update(( balance ) => balance.copyWith(nonEssentialExpenses: value));

  void setInvestments( int value ) => _update(( balance ) => balance.copyWith(investments: value));

  void useRecommended() => _update(( _ ) => UserFinancialBalanceEntity.default503020());

  Future<void> save() async {
    final current = state;
    if ( current is! FinancialStrategyReadyState || !current.canSave ) {
      return;
    }

    emit(current.copyWith(isSaving: true));

    final response = await _userUseCase.updateFinancialBalance(_userMobx.user, current.balance);
    response.fold(
      ( failure ) {
        emit(FinancialStrategyErrorState(message: failure.message, id: _errorId++));
        emit(current);
      },
      ( user ) {
        _userMobx.setUser(user);
        emit(const FinancialStrategySuccessState("toast.success.financial_strategy_updated"));
      },
    );
  }

  void _update( UserFinancialBalanceEntity Function( UserFinancialBalanceEntity balance ) change ) {
    final current = state;
    if ( current is! FinancialStrategyReadyState || current.isSaving ) {
      return;
    }

    emit(current.copyWith(balance: change(current.balance)));
  }
}
