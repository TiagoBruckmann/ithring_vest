part of 'splash_cubit.dart';

abstract class SplashCubitState extends Equatable {
  const SplashCubitState();

  @override
  List<Object?> get props => [];
}

class SplashInitialState extends SplashCubitState {
  const SplashInitialState();
}

class SplashUnauthenticatedState extends SplashCubitState {
  const SplashUnauthenticatedState();
}

class SplashAuthenticatedState extends SplashCubitState {
  final bool isRegisterFinished;
  const SplashAuthenticatedState({ required this.isRegisterFinished });

  @override
  List<Object?> get props => [isRegisterFinished];
}
