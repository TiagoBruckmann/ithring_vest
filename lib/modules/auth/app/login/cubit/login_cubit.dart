import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/session.dart';

part 'login_state.dart';

@injectable
class LoginCubit extends Cubit<LoginState> {
  final AuthUseCase _authUseCase;
  final UserMobx _userMobx;
  LoginCubit(
    this._authUseCase,
    this._userMobx,
  ) : super(const LoginInitialState()) {
    fillFields();
  }

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  /// Only the e-mail is remembered; the password is never stored.
  Future<void> fillFields() async {
    final isRemember = await Session.localStorage.getRememberLogin();
    final email = await Session.localStorage.getLoginEmail();
    if ( isClosed ) {
      return;
    }

    emailController.text = email;
    toggleRemember(isRemember);
  }

  void togglePwdVisibility() {
    final currentState = state;
    if ( currentState is LoginInitialState ) {
      emit(currentState.copyWith(obscurePassword: !currentState.obscurePassword));
    }
  }

  void toggleRemember( bool value ) {
    final currentState = state;
    if ( currentState is LoginInitialState && currentState.rememberMe != value ) {
      emit(currentState.copyWith(rememberMe: value));
    }
  }

  void validateFields() {
    final currentState = state;
    if ( currentState is! LoginInitialState ) {
      return;
    }

    if ( !( formKey.currentState?.validate() ?? false ) ) {
      emit(currentState.copyWith(error: "toast.error.invalid_fields_red_validations"));
      return;
    }

    _login(currentState);
  }

  Future<void> _login( LoginInitialState currentState ) async {
    emit(const LoginLoadingState());

    final response = await _authUseCase.loginWithEmail(
      emailController.text.trim(),
      passwordController.text,
      currentState.rememberMe,
    );

    if ( isClosed ) {
      return;
    }

    response.fold(
      ( failure ) => emit(currentState.copyWith(error: failure.message)),
      ( user ) {
        _userMobx.setUser(user);
        emit(LoginSuccessState(isRegisterFinished: user.isRegisterFinished));
      },
    );
  }

  Future<void> forgotPassword( String email ) async {
    final currentState = state;
    if ( currentState is! LoginInitialState ) {
      return;
    }

    // The format itself is validated by Firebase (invalid-email -> InvalidEmailFailure).
    if ( email.trim().isEmpty ) {
      emit(currentState.copyWith(error: "validations.invalid.email"));
      return;
    }

    emit(const LoginLoadingState());
    final response = await _authUseCase.forgotPassword(email.trim());
    if ( isClosed ) {
      return;
    }

    response.fold(
      ( failure ) => emit(currentState.copyWith(error: failure.message)),
      ( _ ) => emit(currentState.copyWith(info: "toast.success.password_reset_sent")),
    );
  }

  @override
  Future<void> close() {
    emailController.dispose();
    passwordController.dispose();
    return super.close();
  }
}
