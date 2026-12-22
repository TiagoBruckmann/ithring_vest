part of 'settings_cubit.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsInitialState extends SettingsState {
  const SettingsInitialState();
}

class SettingsLoadingState extends SettingsState {
  const SettingsLoadingState();
}

/// Currencies available for the main currency and the installed version.
class SettingsSuccessState extends SettingsState {
  final List<CoinEntity> coins;
  final String version;
  final bool isSaving;
  const SettingsSuccessState({ required this.coins, required this.version, this.isSaving = false });

  SettingsSuccessState copyWith({ bool? isSaving }) {
    return SettingsSuccessState(coins: coins, version: version, isSaving: isSaving ?? this.isSaving);
  }

  @override
  List<Object?> get props => [coins, version, isSaving];
}

/// The currencies could not be loaded: the page offers a retry.
class SettingsErrorState extends SettingsState {
  final String message;
  const SettingsErrorState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot message shown by the page listener. The cubit emits the screen state right after it.
class SettingsMessageState extends SettingsState {
  final String message;
  final bool isError;
  final int id;
  const SettingsMessageState({ required this.message, required this.isError, required this.id });

  @override
  List<Object?> get props => [message, isError, id];
}
