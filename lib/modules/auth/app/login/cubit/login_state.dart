part of 'login_cubit.dart';

abstract class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

class LoginInitialState extends LoginState {
  final bool obscurePassword;
  final bool rememberMe;
  final String? error;
  final String? info;
  const LoginInitialState({
    this.obscurePassword = true,
    this.rememberMe = true,
    this.error,
    this.info,
  });

  /// [error] and [info] are one-shot messages: they are cleared unless informed again.
  LoginInitialState copyWith({
    bool? obscurePassword,
    bool? rememberMe,
    String? error,
    String? info,
  }) {
    return LoginInitialState(
      obscurePassword: obscurePassword ?? this.obscurePassword,
      rememberMe: rememberMe ?? this.rememberMe,
      error: error,
      info: info,
    );
  }

  @override
  List<Object?> get props => [obscurePassword, rememberMe, error, info];
}

class LoginLoadingState extends LoginState {
  const LoginLoadingState();
}

class LoginSuccessState extends LoginState {
  final bool isRegisterFinished;
  const LoginSuccessState({ required this.isRegisterFinished });

  @override
  List<Object?> get props => [isRegisterFinished];
}
