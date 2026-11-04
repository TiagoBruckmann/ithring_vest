import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class CategoryUseCase {
  final CategoryRepo _repo;
  CategoryUseCase( this._repo );

  Future<Either<Failure, List<CategoryEntity>>> getDefaultCategories() async {
    return _repo.getDefaultCategories();
  }

  Future<Either<Failure, List<CategoryEntity>>> getUserCategories() async {
    return _repo.getUserCategories();
  }

  /// When the user is in the categories register step, the step is advanced in the same write.
  Future<Either<Failure, List<CategoryEntity>>> createUserCategories( List<CategoryEntity> categories, { required UserEntity user }) async {
    final isRegisterStep = user.stepMissing.trim() == StepMissingEnum.categories.name;
    return _repo.createUserCategories(
      categories,
      userStatus: isRegisterStep ? user.updStatusRegisterJson() : null,
    );
  }

  Future<Either<Failure, void>> createUserCategory( CategoryEntity category ) async {
    return _repo.createUserCategory(category.toJson());
  }

  /// When the user is in the selected categories register step, the step is advanced in the same write.
  Future<Either<Failure, void>> updateUserCategories( List<CategoryEntity> categories, { required UserEntity user }) async {
    final isRegisterStep = user.stepMissing.trim() == StepMissingEnum.categoriesSelected.name;
    return _repo.updateUserCategories(
      categories,
      userStatus: isRegisterStep ? user.updStatusRegisterJson() : null,
    );
  }

  Future<Either<Failure, void>> updateUserCategory( CategoryEntity category ) async {
    return _repo.updateUserCategory(category.updateJson());
  }

}
