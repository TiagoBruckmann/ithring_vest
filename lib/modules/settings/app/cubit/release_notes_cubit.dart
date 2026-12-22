import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_info.dart';
import 'package:ithring_vest/core/domain/usecases/release_note_use_case.dart';

part 'release_notes_state.dart';

@injectable
class ReleaseNotesCubit extends Cubit<ReleaseNotesState> {
  final ReleaseNoteUseCase _releaseNoteUseCase;
  final AppInfo _appInfo;

  ReleaseNotesCubit( this._releaseNoteUseCase, this._appInfo ) : super(const ReleaseNotesInitialState());

  @override
  void emit( ReleaseNotesState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// Loads the release notes in [languageCode] (the app language) and the installed version.
  Future<void> load( String languageCode ) async {
    emit(const ReleaseNotesLoadingState());

    final ( result, version ) = await ( _releaseNoteUseCase.getReleaseNotes(languageCode), _appInfo.version() ).wait;
    result.fold(
      ( failure ) => emit(ReleaseNotesErrorState(failure.message)),
      ( notes ) => emit(ReleaseNotesSuccessState(notes: notes, currentVersion: version)),
    );
  }
}
