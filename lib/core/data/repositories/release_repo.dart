import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/release_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class ReleaseRepo {
  Future<Either<Failure, ReleaseEntity>> createRelease( ReleaseEntity release );
  Future<Either<Failure, void>> updateRelease( ReleaseEntity previous, ReleaseEntity release );
  Future<Either<Failure, void>> deleteRelease( ReleaseEntity release );
  Future<Either<Failure, List<ReleaseEntity>>> getLastReleases( int limit );
  Future<Either<Failure, List<ReleaseEntity>>> getMonthReleases({ required String monthKey, required int limit, ReleaseEntity? startAfter });
  Future<Either<Failure, List<ReleaseEntity>>> getMonthInvestments( String monthKey );
}

@Injectable(as: ReleaseRepo)
class ReleaseRepoImpl implements ReleaseRepo {
  final ReleaseDataSource _dataSource;
  ReleaseRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, ReleaseEntity>> createRelease( ReleaseEntity release ) async {
    try {
      final model = ReleaseModel.fromEntity(release);
      await _dataSource.createRelease(model);
      return right(model);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateRelease( ReleaseEntity previous, ReleaseEntity release ) async {
    try {
      await _dataSource.updateRelease(ReleaseModel.fromEntity(previous), ReleaseModel.fromEntity(release));
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteRelease( ReleaseEntity release ) async {
    try {
      await _dataSource.deleteRelease(ReleaseModel.fromEntity(release));
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ReleaseEntity>>> getLastReleases( int limit ) async {
    try {
      final result = await _dataSource.getLastReleases(limit);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ReleaseEntity>>> getMonthReleases({ required String monthKey, required int limit, ReleaseEntity? startAfter }) async {
    try {
      final result = await _dataSource.getMonthReleases(
        monthKey: monthKey,
        limit: limit,
        startAfter: ( startAfter == null ) ? null : ReleaseModel.fromEntity(startAfter),
      );
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ReleaseEntity>>> getMonthInvestments( String monthKey ) async {
    try {
      final result = await _dataSource.getMonthInvestments(monthKey);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
