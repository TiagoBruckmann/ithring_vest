import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/release_note_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/release_note_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockReleaseNoteRepo repo;

  setUp( () {
    repo = MockReleaseNoteRepo();
  } );

  group( 'ReleaseNoteUseCase.getReleaseNotes', () {
    test( 'should return the notes of the language', () async {
      // Arrange
      when(() => repo.getReleaseNotes("pt")).thenAnswer((_) async => right(releaseNotes));

      // Act
      final result = await ReleaseNoteUseCase(repo).getReleaseNotes("pt");

      // Assert
      expect(result.getRight().toNullable(), releaseNotes);
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.getReleaseNotes(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));

      // Act
      final result = await ReleaseNoteUseCase(repo).getReleaseNotes("en");

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );
}
