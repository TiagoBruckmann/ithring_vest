import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_info.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';

part 'settings_state.dart';

/// User settings: the main currency (the only preference for now) and the app version.
@injectable
class SettingsCubit extends Cubit<SettingsState> {
  final CoinUseCase _coinUseCase;
  final UserUseCase _userUseCase;
  final UserMobx _userMobx;
  final AppInfo _appInfo;
  SettingsCubit( this._coinUseCase, this._userUseCase, this._userMobx, this._appInfo ) : super(const SettingsInitialState());

  int _messageId = 0;

  @override
  void emit( SettingsState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  Future<void> load() async {
    emit(const SettingsLoadingState());

    final responses = await (_coinUseCase.getCoins(), _appInfo.version()).wait;
    responses.$1.fold(
      ( failure ) => emit(SettingsErrorState(failure.message)),
      ( coins ) => emit(SettingsSuccessState(coins: coins, version: responses.$2)),
    );
  }

  /// Saves [coin] as the main currency and reloads the user data, so the patrimony, the analysis
  /// and the financial health are converted to it.
  Future<void> changeCoin( CoinEntity coin ) async {
    final current = state;
    if ( current is! SettingsSuccessState || current.isSaving ) {
      return;
    }

    emit(current.copyWith(isSaving: true));

    final response = await _userUseCase.updateMainCoin(_userMobx.user, coin);
    final failure = response.getLeft().toNullable();
    final user = response.toNullable();
    if ( failure != null || user == null ) {
      _emitMessage(failure?.message ?? "toast.error.general", isError: true);
      emit(current);
      return;
    }

    _userMobx.setUser(user);
    await _userMobx.loadUserData(forceRefresh: true);

    _emitMessage("toast.success.main_coin_updated", isError: false);
    emit(current);
  }

  void _emitMessage( String message, { required bool isError } ) {
    emit(SettingsMessageState(message: message, isError: isError, id: _messageId++));
  }
}
