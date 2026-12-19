import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/goal_model.dart';
import 'package:ithring_vest/core/data/repositories/goal_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockGoalDataSource dataSource;
  late GoalRepoImpl repo;

  final now = DateTime.utc(2026, 11, 19, 12);

  setUpAll( () {
    registerFallbackValue(<String, dynamic>{});
  } );

  setUp( () {
    dataSource = MockGoalDataSource();
    repo = GoalRepoImpl(dataSource);
  } );

  group( 'GoalRepoImpl.getGoals', () {
    test( 'should return the goals of the data source', () async {
      // Arrange
      final goal = GoalModel.fromEntity(buildGoal());
      when(dataSource.getGoals).thenAnswer((_) async => [goal]);

      // Act
      final result = await repo.getGoals();

      // Assert
      expect(result.getRight().toNullable(), [goal]);
    } );

    test( 'should return UnauthorizedFailure when the data source throws UnauthorizedException', () async {
      // Arrange
      when(dataSource.getGoals).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      // Act
      final result = await repo.getGoals();

      // Assert
      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );

  group( 'GoalRepoImpl.createGoal', () {
    test( 'should save the full document and return the goal with its id', () async {
      // Arrange
      when(() => dataSource.createGoal(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.createGoal(buildGoal(), now: now);

      // Assert
      final json = verify(() => dataSource.createGoal(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["id"], "goal");
      expect(json["account_id"], "account");
      expect(json["coin_acronym"], "BRL");
      expect(json["created_at"], "2026-11-19T12:00:00.000Z");
      expect(result.getRight().toNullable()?.props, buildGoal().props);
    } );

    test( 'should generate the id of a new goal and return it', () async {
      // Arrange
      when(() => dataSource.createGoal(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.createGoal(buildGoal(id: ""), now: now);

      // Assert
      final json = verify(() => dataSource.createGoal(captureAny())).captured.single as Map<String, dynamic>;
      final created = result.getRight().toNullable();
      expect(created?.id, hasLength(20));
      expect(json["id"], created?.id);
    } );

    test( 'should return ServerFailure when the data source throws ServerExceptions', () async {
      // Arrange
      when(() => dataSource.createGoal(any())).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await repo.createGoal(buildGoal(), now: now);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'GoalRepoImpl.updateGoal', () {
    test( 'should save only the fields that can change', () async {
      // Arrange
      when(() => dataSource.updateGoal(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.updateGoal(buildGoal(name: "Europe"), now: now);

      // Assert
      final json = verify(() => dataSource.updateGoal(captureAny())).captured.single as Map<String, dynamic>;
      expect(result.isRight(), isTrue);
      expect(json["name"], "Europe");
      expect(json["updated_at"], "2026-11-19T12:00:00.000Z");
      expect(json.containsKey("account_id"), isFalse);
      expect(json.containsKey("coin_acronym"), isFalse);
    } );

    test( 'should return GeneralFailure when the data source throws GeneralException', () async {
      // Arrange
      when(() => dataSource.updateGoal(any())).thenThrow(GeneralException("boom"));

      // Act
      final result = await repo.updateGoal(buildGoal(), now: now);

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );

  group( 'GoalRepoImpl.deleteGoal', () {
    test( 'should delete the goal by id', () async {
      // Arrange
      when(() => dataSource.deleteGoal(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.deleteGoal("goal");

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteGoal("goal")).called(1);
    } );

    test( 'should return ServerFailure when the data source throws ServerExceptions', () async {
      // Arrange
      when(() => dataSource.deleteGoal(any())).thenThrow(ServerExceptions("toast.error.server"));

      // Act
      final result = await repo.deleteGoal("goal");

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
