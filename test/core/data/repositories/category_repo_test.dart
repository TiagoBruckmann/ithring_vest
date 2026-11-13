import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockCategoryDataSource dataSource;
  late CategoryRepoImpl repo;

  final category = CategoryModel.fromJson(categoryJson(id: "house", isEssentialExpense: true));

  setUpAll( () {
    registerFallbackValue(<CategoryModel>[]);
    registerFallbackValue(category);
  } );

  setUp( () {
    dataSource = MockCategoryDataSource();
    repo = CategoryRepoImpl(dataSource);
  } );

  group( 'CategoryRepoImpl.getDefaultCategories', () {
    test( 'should return the default categories', () async {
      when(() => dataSource.getDefaultCategories()).thenAnswer((_) async => [category]);

      final result = await repo.getDefaultCategories();

      expect(result.getRight().toNullable(), [category]);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.getDefaultCategories()).thenThrow(ServerExceptions("toast.error.server"));

      final result = await repo.getDefaultCategories();

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CategoryRepoImpl.getUserCategories', () {
    test( 'should return the categories of the user', () async {
      when(() => dataSource.getUserCategories()).thenAnswer((_) async => [category]);

      final result = await repo.getUserCategories();

      expect(result.getRight().toNullable(), [category]);
    } );
  } );

  group( 'CategoryRepoImpl.createUserCategories', () {
    test( 'should generate ids for new categories and keep the existing ones', () async {
      // Arrange
      when(() => dataSource.createUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async {});
      const newCategory = CategoryEntity.empty();

      // Act
      final result = await repo.createUserCategories([category, newCategory], userStatus: {"step_missing": "categoriesSelected"});

      // Assert
      final saved = result.getRight().toNullable() ?? [];
      expect(saved.first.id, "house");
      expect(saved.last.id, hasLength(20));
      expect(saved.first.coinAcronym, "BRL");
      verify(() => dataSource.createUserCategories(any(), userStatus: {"step_missing": "categoriesSelected"})).called(1);
    } );

    test( 'should return UnauthorizedFailure when there is no signed in user', () async {
      when(() => dataSource.createUserCategories(any(), userStatus: any(named: "userStatus"))).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      final result = await repo.createUserCategories([category]);

      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );

  group( 'CategoryRepoImpl.createUserCategory', () {
    test( 'should generate the id of a new category and return the saved model', () async {
      when(() => dataSource.createUserCategory(any())).thenAnswer((_) async {});
      final newCategory = CategoryEntity("", "Mercado", null, false, true, 30000, 0, 0, 2, coinAcronym: "BRL", coinSymbol: "R\$", thousandSeparator: ".", decimalSeparator: ",");

      final result = await repo.createUserCategory(newCategory);

      final saved = verify(() => dataSource.createUserCategory(captureAny())).captured.single as CategoryModel;
      expect(saved.id, hasLength(20));
      expect(saved.name, "Mercado");
      expect(result.getRight().toNullable()?.id, saved.id);
    } );

    test( 'should return GeneralFailure when the data source fails', () async {
      when(() => dataSource.createUserCategory(any())).thenThrow(GeneralException("boom"));

      final result = await repo.createUserCategory(category);

      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );

  group( 'CategoryRepoImpl.updateUserCategories', () {
    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.updateUserCategories(any(), userStatus: any(named: "userStatus"))).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.updateUserCategories([category]);

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CategoryRepoImpl.updateUserCategory', () {
    test( 'should return Right when the category is updated', () async {
      when(() => dataSource.updateUserCategory(any())).thenAnswer((_) async {});

      final result = await repo.updateUserCategory({"id": "house", "value_spent": 100});

      expect(result.isRight(), isTrue);
      verify(() => dataSource.updateUserCategory({"id": "house", "value_spent": 100})).called(1);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.updateUserCategory(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.updateUserCategory({"id": "house"});

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CategoryRepoImpl.deleteUserCategory', () {
    test( 'should return Right when the category is deleted', () async {
      when(() => dataSource.deleteUserCategory(any())).thenAnswer((_) async {});

      final result = await repo.deleteUserCategory("house");

      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteUserCategory("house")).called(1);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.deleteUserCategory(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.deleteUserCategory("house");

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
