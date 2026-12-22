import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/release_note_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class ReleaseNoteRepo {
  Future<Either<Failure, List<ReleaseNoteEntity>>> getReleaseNotes( String languageCode );
}

@Injectable(as: ReleaseNoteRepo)
class ReleaseNoteRepoImpl implements ReleaseNoteRepo {
  final ReleaseNoteDataSource _dataSource;
  ReleaseNoteRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<ReleaseNoteEntity>>> getReleaseNotes( String languageCode ) async {
    try {
      final result = await _dataSource.getReleaseNotes(languageCode);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
