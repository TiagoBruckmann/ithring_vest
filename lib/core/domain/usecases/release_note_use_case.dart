import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/release_note_repo.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class ReleaseNoteUseCase {
  final ReleaseNoteRepo _repo;
  ReleaseNoteUseCase( this._repo );

  /// Release notes in [languageCode] ("pt", "en"; others fall back to English), newest version first.
  Future<Either<Failure, List<ReleaseNoteEntity>>> getReleaseNotes( String languageCode ) async {
    return _repo.getReleaseNotes(languageCode);
  }
}
