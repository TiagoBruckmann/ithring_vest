import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/settings/app/cubit/release_notes_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/release_note_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockReleaseNoteUseCase useCase;
  late MockAppInfo appInfo;

  setUp( () {
    useCase = MockReleaseNoteUseCase();
    appInfo = MockAppInfo();
    when(appInfo.version).thenAnswer((_) async => "1.0.0");
  } );

  group( 'ReleaseNotesCubit.load', () {
    blocTest<ReleaseNotesCubit, ReleaseNotesState>(
      'emits [Loading, Success] with the notes of the language and the installed version',
      build: () {
        when(() => useCase.getReleaseNotes("pt")).thenAnswer((_) async => right(releaseNotes));
        return ReleaseNotesCubit(useCase, appInfo);
      },
      act: ( cubit ) => cubit.load("pt"),
      expect: () => [
        const ReleaseNotesLoadingState(),
        const ReleaseNotesSuccessState(notes: releaseNotes, currentVersion: "1.0.0"),
      ],
    );

    blocTest<ReleaseNotesCubit, ReleaseNotesState>(
      'emits [Loading, Error] when the notes cannot be loaded',
      build: () {
        when(() => useCase.getReleaseNotes(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
        return ReleaseNotesCubit(useCase, appInfo);
      },
      act: ( cubit ) => cubit.load("en"),
      expect: () => [
        const ReleaseNotesLoadingState(),
        const ReleaseNotesErrorState("toast.error.general"),
      ],
    );

    test( 'should not emit after being closed', () async {
      // Arrange
      when(() => useCase.getReleaseNotes(any())).thenAnswer((_) async => right(releaseNotes));
      final cubit = ReleaseNotesCubit(useCase, appInfo);
      final states = <ReleaseNotesState>[];
      final subscription = cubit.stream.listen(states.add);

      // Act
      final loading = cubit.load("pt");
      await cubit.close();
      await loading;
      await subscription.cancel();

      // Assert
      expect(cubit.state, const ReleaseNotesLoadingState());
      expect(states.whereType<ReleaseNotesSuccessState>(), isEmpty);
    } );

    test( 'should start in the initial state', () {
      expect(ReleaseNotesCubit(useCase, appInfo).state, const ReleaseNotesInitialState());
    } );
  } );
}
