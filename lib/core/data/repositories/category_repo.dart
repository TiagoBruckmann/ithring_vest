import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/category_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class CategoryRepo {
  Future<Either<Failure, List<CategoryEntity>>> getDefaultCategories();
  Future<Either<Failure, List<CategoryEntity>>> getUserCategories();
  Future<Either<Failure, List<CategoryEntity>>> createUserCategories( List<CategoryEntity> categories, { Map<String, dynamic>? userStatus } );
  Future<Either<Failure, void>> updateUserCategories( List<CategoryEntity> categories, { Map<String, dynamic>? userStatus } );
  Future<Either<Failure, void>> createUserCategory( Map<String, dynamic> json );
  Future<Either<Failure, void>> updateUserCategory( Map<String, dynamic> json );
}

@Injectable(as: CategoryRepo)
class CategoryRepoImpl implements CategoryRepo {
  final CategoryDataSource _dataSource;
  CategoryRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<CategoryEntity>>> getDefaultCategories() async {
    try {
      final result = await _dataSource.getDefaultCategories();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<CategoryEntity>>> getUserCategories() async {
    try {
      final result = await _dataSource.getUserCategories();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<CategoryEntity>>> createUserCategories( List<CategoryEntity> categories, { Map<String, dynamic>? userStatus } ) async {
    try {
      final List<CategoryModel> list = categories.map(CategoryModel.fromEntity).toList();
      await _dataSource.createUserCategories(list, userStatus: userStatus);
      return right(list);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> createUserCategory( Map<String, dynamic> json ) async {
    try {
      await _dataSource.createUserCategory(json);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateUserCategories( List<CategoryEntity> categories, { Map<String, dynamic>? userStatus } ) async {
    try {
      final List<CategoryModel> list = categories.map(CategoryModel.fromEntity).toList();
      await _dataSource.updateUserCategories(list, userStatus: userStatus);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateUserCategory( Map<String, dynamic> json ) async {
    try {
      await _dataSource.updateUserCategory(json);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

}
