import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../../../helpers/mocks.dart';

void main() {
  late MockGoalUseCase useCase;
  late GoalMobx store;

  void stubGoals( Either<Failure, List<GoalEntity>> response ) {
    when(useCase.getGoals).thenAnswer((_) async => response);
  }

  setUp( () {
    useCase = MockGoalUseCase();
    store = GoalMobx(useCase);
  } );

  group( 'GoalMobx.getGoals', () {
    test( 'should load the goals sorted by name, ignoring the case', () async {
      // Arrange
      stubGoals(right([buildGoal(id: "c", name: "trip"), buildGoal(id: "a", name: "Car"), buildGoal(id: "b", name: "house")]));

      // Act
      await store.getGoals();

      // Assert
      expect(store.goals.map((goal) => goal.id), ["a", "b", "c"]);
      expect(store.isLoaded, isTrue);
      expect(store.loadResult, isNull);
    } );

    test( 'should load once per session', () async {
      // Arrange
      stubGoals(right([buildGoal()]));
      await store.getGoals();

      // Act
      await store.getGoals();

      // Assert
      verify(useCase.getGoals).called(1);
      expect(store.goals, hasLength(1));
    } );

    test( 'should load again when forced, replacing the goals', () async {
      // Arrange
      stubGoals(right([buildGoal(id: "old")]));
      await store.getGoals();
      stubGoals(right([buildGoal(id: "new")]));

      // Act
      await store.getGoals(forceRefresh: true);

      // Assert
      verify(useCase.getGoals).called(2);
      expect(store.goals.map((goal) => goal.id), ["new"]);
    } );

    test( 'should share the request in progress with the callers that arrive before it ends', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<GoalEntity>>>();
      when(useCase.getGoals).thenAnswer((_) => completer.future);

      // Act
      final first = store.getGoals();
      final second = store.getGoals();
      completer.complete(right([buildGoal()]));
      await Future.wait([first, second]);

      // Assert
      verify(useCase.getGoals).called(1);
      expect(store.goals, hasLength(1));
    } );

    test( 'should start a new request when forced while another is in progress', () async {
      // Arrange
      final first = Completer<Either<Failure, List<GoalEntity>>>();
      final second = Completer<Either<Failure, List<GoalEntity>>>();
      final responses = [first, second];
      when(useCase.getGoals).thenAnswer((_) => responses.removeAt(0).future);

      // Act
      final firstLoad = store.getGoals();
      final secondLoad = store.getGoals(forceRefresh: true);
      second.complete(right([buildGoal(id: "second")]));
      await secondLoad;
      first.complete(right([buildGoal(id: "first")]));
      await firstLoad;

      // Assert
      verify(useCase.getGoals).called(2);
      expect(store.isLoaded, isTrue);
    } );

    test( 'should keep the goals and expose the failure when the load fails', () async {
      // Arrange
      stubGoals(right([buildGoal()]));
      await store.getGoals();
      stubGoals(left(ServerFailure("toast.error.server")));

      // Act
      await store.getGoals(forceRefresh: true);

      // Assert
      expect(store.loadResult, isA<StoreFailure>());
      expect(store.loadResult?.message, "toast.error.server");
      expect(store.goals, hasLength(1));
    } );

    test( 'should not be loaded after a failure on the first load, and retry on the next call', () async {
      // Arrange
      stubGoals(left(ServerFailure("toast.error.server")));
      await store.getGoals();
      stubGoals(right([buildGoal()]));

      // Act
      final wasLoaded = store.isLoaded;
      await store.getGoals();

      // Assert
      expect(wasLoaded, isFalse);
      expect(store.isLoaded, isTrue);
      expect(store.loadResult, isNull);
      verify(useCase.getGoals).called(2);
    } );
  } );

  group( 'GoalMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      // Arrange
      stubGoals(right([buildGoal()]));
      await store.getGoals();

      // Act
      store.reset();

      // Assert
      expect(store.goals, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.loadResult, isNull);
    } );

    test( 'should load again after the reset', () async {
      // Arrange
      stubGoals(right([buildGoal()]));
      await store.getGoals();
      store.reset();

      // Act
      await store.getGoals();

      // Assert
      verify(useCase.getGoals).called(2);
      expect(store.goals, hasLength(1));
    } );
  } );
}
