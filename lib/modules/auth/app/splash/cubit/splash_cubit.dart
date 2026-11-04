import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';

part 'splash_cubit_state.dart';

@injectable
class SplashCubit extends Cubit<SplashCubitState> {
  final AuthUseCase _authUseCase;
  final UserMobx _userMobx;
  SplashCubit(
    this._authUseCase,
    this._userMobx,
  ) : super(const SplashInitialState()) {
    _init();
  }

  Future<void> _init() async {
    final response = await _authUseCase.verifyConnection();
    if ( isClosed ) {
      return;
    }

    response.fold(
      ( failure ) => emit(const SplashUnauthenticatedState()),
      ( user ) {
        _userMobx.setUser(user);
        emit(SplashAuthenticatedState(isRegisterFinished: user.isRegisterFinished));
      },
    );
  }

}
