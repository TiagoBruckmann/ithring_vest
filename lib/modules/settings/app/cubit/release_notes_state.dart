part of 'release_notes_cubit.dart';

abstract class ReleaseNotesState extends Equatable {
  const ReleaseNotesState();

  @override
  List<Object?> get props => [];
}

class ReleaseNotesInitialState extends ReleaseNotesState {
  const ReleaseNotesInitialState();
}

class ReleaseNotesLoadingState extends ReleaseNotesState {
  const ReleaseNotesLoadingState();
}

/// Release notes (newest version first) and the installed version, to highlight it.
class ReleaseNotesSuccessState extends ReleaseNotesState {
  final List<ReleaseNoteEntity> notes;
  final String currentVersion;
  const ReleaseNotesSuccessState({ required this.notes, required this.currentVersion });

  @override
  List<Object?> get props => [notes, currentVersion];
}

class ReleaseNotesErrorState extends ReleaseNotesState {
  final String message;
  const ReleaseNotesErrorState( this.message );

  @override
  List<Object?> get props => [message];
}
