import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';

@injectable
class CategoryUseCase {
  final CategoryRepo _repo;
  final AppClock _clock;
  CategoryUseCase( this._repo, this._clock );

  /// Current budget month (yyyy-MM, local): the month of [getUserCategories] without a month key.
  String get currentMonthKey => ReleaseEntity.monthKeyOf(_clock.now());

  Future<Either<Failure, List<CategoryEntity>>> getDefaultCategories() async {
    return _repo.getDefaultCategories();
  }

  /// Categories of the budget month [monthKey] (yyyy-MM); the current month when null.
  Future<Either<Failure, List<CategoryEntity>>> getUserCategories( { String? monthKey } ) async {
    return _repo.getUserCategories(monthKey: monthKey);
  }

  /// When the user is in the categories register step, the step is advanced in the same write.
  Future<Either<Failure, List<CategoryEntity>>> createUserCategories( List<CategoryEntity> categories, { required UserEntity user }) async {
    final isRegisterStep = user.stepMissing.trim() == StepMissingEnum.categories.name;
    return _repo.createUserCategories(
      categories,
      userStatus: isRegisterStep ? user.updStatusRegisterJson() : null,
    );
  }

  static const int nameMinLength = 3;
  static const int nameMaxLength = 50;

  /// Returns the i18n key of the problem with [name], or null when it is valid.
  /// [takenNames] are the names shown to the user (default categories store an i18n key, so the
  /// UI informs the translated names); the comparison ignores case and surrounding spaces.
  String? validateName( String name, { Iterable<String> takenNames = const [] }) {
    final value = name.trim();
    if ( value.length < nameMinLength || value.length > nameMaxLength ) {
      return "validations.invalid.category_name";
    }

    final normalized = value.toLowerCase();
    if ( takenNames.any((taken) => taken.trim().toLowerCase() == normalized) ) {
      return "validations.invalid.category_name_taken";
    }

    return null;
  }

  /// Creates a category in the current budget month. The name must be unique in the month and the
  /// monthly limit greater than zero.
  Future<Either<Failure, CategoryEntity>> createUserCategory( CategoryEntity category, { Iterable<String> takenNames = const [] }) async {
    final nameError = validateName(category.name, takenNames: takenNames);
    if ( nameError != null ) {
      return left(BusinessRuleFailure(nameError));
    }

    if ( category.valueLimit <= 0 ) {
      return left(BusinessRuleFailure("validations.invalid.value_limit_category"));
    }

    return _repo.createUserCategory(category);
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
    if ( category.valueLimit <= 0 ) {
      return left(BusinessRuleFailure("validations.invalid.value_limit_category"));
    }

    return _repo.updateUserCategory(category.updateJson());
  }

  /// A category cannot be deleted while it has a spent value in the month (product rule).
  Future<Either<Failure, void>> deleteUserCategory( CategoryEntity category ) async {
    if ( category.valueSpent != 0 ) {
      return left(BusinessRuleFailure("toast.error.category_with_expense"));
    }

    return _repo.deleteUserCategory(category.id);
  }

}
