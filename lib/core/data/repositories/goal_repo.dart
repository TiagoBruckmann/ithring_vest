import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/goal_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/goal_model.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class GoalRepo {
  Future<Either<Failure, List<GoalEntity>>> getGoals();
  Future<Either<Failure, GoalEntity>> createGoal( GoalEntity goal, { required DateTime now });
  Future<Either<Failure, void>> updateGoal( GoalEntity goal, { required DateTime now });
  Future<Either<Failure, void>> deleteGoal( String goalId );
}

@Injectable(as: GoalRepo)
class GoalRepoImpl implements GoalRepo {
  final GoalDataSource _dataSource;
  GoalRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<GoalEntity>>> getGoals() async {
    try {
      return right(await _dataSource.getGoals());
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, GoalEntity>> createGoal( GoalEntity goal, { required DateTime now }) async {
    try {
      final model = GoalModel.fromEntity(goal);
      await _dataSource.createGoal(model.toJson(now: now));
      return right(model);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateGoal( GoalEntity goal, { required DateTime now }) async {
    try {
      await _dataSource.updateGoal(GoalModel.fromEntity(goal).updateJson(now: now));
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteGoal( String goalId ) async {
    try {
      await _dataSource.deleteGoal(goalId);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
