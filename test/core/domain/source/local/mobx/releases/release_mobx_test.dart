import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../../../helpers/mocks.dart';

void main() {
  late MockReleaseUseCase useCase;
  late ReleaseMobx store;

  setUp( () {
    useCase = MockReleaseUseCase();
    store = ReleaseMobx(useCase);
  } );

  group( 'ReleaseMobx.getLastReleases', () {
    test( 'should load the releases once per session', () async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease()]));

      // Act
      await store.getLastReleases();
      await store.getLastReleases();

      // Assert
      expect(store.isLoaded, isTrue);
      expect(store.lastReleases, [buildRelease()]);
      verify(useCase.getLastReleases).called(1);
    } );

    test( 'should reload when forced, replacing the list', () async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease()]));
      await store.getLastReleases();
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease(id: "a"), buildRelease(id: "b")]));

      // Act
      await store.getLastReleases(forceRefresh: true);

      // Assert
      expect(store.lastReleases.map((release) => release.id), ["a", "b"]);
    } );

    test( 'should expose the failure and keep the list not loaded', () async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.getLastReleases();

      // Assert
      expect(( store.loadResult as StoreFailure ).message, "toast.error.server");
      expect(store.isLoaded, isFalse);
      expect(store.lastReleases, isEmpty);
    } );

    test( 'should clear the previous failure on a new attempt', () async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.getLastReleases();
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease()]));

      // Act
      await store.getLastReleases();

      // Assert
      expect(store.loadResult, isNull);
      expect(store.isLoaded, isTrue);
    } );
  } );

  group( 'ReleaseMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease()]));
      await store.getLastReleases();

      // Act
      store.reset();

      // Assert
      expect(store.lastReleases, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.loadResult, isNull);
    } );
  } );
}
