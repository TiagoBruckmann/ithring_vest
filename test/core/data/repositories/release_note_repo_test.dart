import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/release_note_model.dart';
import 'package:ithring_vest/core/data/repositories/release_note_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockReleaseNoteDataSource dataSource;

  setUp( () {
    dataSource = MockReleaseNoteDataSource();
  } );

  group( 'ReleaseNoteRepoImpl.getReleaseNotes', () {
    test( 'should return the notes of the data source', () async {
      // Arrange
      const note = ReleaseNoteModel(version: "1.0.0", items: []);
      when(() => dataSource.getReleaseNotes("pt")).thenAnswer((_) async => [note]);

      // Act
      final result = await ReleaseNoteRepoImpl(dataSource).getReleaseNotes("pt");

      // Assert
      expect(result.getRight().toNullable(), [note]);
    } );

    test( 'should convert an error into a failure', () async {
      // Arrange
      when(() => dataSource.getReleaseNotes(any())).thenThrow(GeneralException("toast.error.general"));

      // Act
      final result = await ReleaseNoteRepoImpl(dataSource).getReleaseNotes("en");

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );
}
