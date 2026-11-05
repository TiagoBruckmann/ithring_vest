import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockCategoryRepo repo;
  late CategoryUseCase useCase;

  setUpAll( () {
    registerFallbackValue(<CategoryEntity>[]);
    registerFallbackValue(<String, dynamic>{});
  } );

  setUp( () {
    Session.user = buildUser();
    repo = MockCategoryRepo();
    useCase = CategoryUseCase(repo);
  } );

  group( 'CategoryUseCase reads', () {
    test( 'should return the default categories', () async {
      // Arrange
      when(() => repo.getDefaultCategories()).thenAnswer((_) async => right([buildCategory(coin: null)]));

      // Act
      final result = await useCase.getDefaultCategories();

      // Assert
      expect(result.getOrElse((_) => []), [buildCategory(coin: null)]);
    } );

    test( 'should return the user categories failure', () async {
      // Arrange
      when(() => repo.getUserCategories()).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.user_unauthorized")));

      // Act
      final result = await useCase.getUserCategories();

      // Assert
      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.user_unauthorized"));
    } );
  } );

  group( 'CategoryUseCase.createUserCategories', () {
    test( 'should advance the register step in the same write when the user is in the categories step', () async {
      // Arrange
      final user = buildUser(stepMissing: StepMissingEnum.categories.name, isRegisterFinished: false);
      when(() => repo.createUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => right([]));

      // Act
      await useCase.createUserCategories([buildCategory()], user: user);

      // Assert
      final status = verify(() => repo.createUserCategories(any(), userStatus: captureAny(named: "userStatus"))).captured.single as Map<String, dynamic>;
      expect(status["step_missing"], StepMissingEnum.categoriesSelected.name);
      expect(status["is_register_finished"], isFalse);
    } );

    test( 'should not touch the user status outside the categories step', () async {
      // Arrange
      final user = buildUser(stepMissing: StepMissingEnum.accounts.name, isRegisterFinished: false);
      when(() => repo.createUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.createUserCategories([buildCategory()], user: user);

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      final status = verify(() => repo.createUserCategories(any(), userStatus: captureAny(named: "userStatus"))).captured.single;
      expect(status, isNull);
    } );
  } );

  group( 'CategoryUseCase.updateUserCategories', () {
    test( 'should advance the register step in the same write when the user is in the selected categories step', () async {
      // Arrange
      final user = buildUser(stepMissing: StepMissingEnum.categoriesSelected.name, isRegisterFinished: false);
      when(() => repo.updateUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => right(null));

      // Act
      await useCase.updateUserCategories([buildCategory()], user: user);

      // Assert
      final status = verify(() => repo.updateUserCategories(any(), userStatus: captureAny(named: "userStatus"))).captured.single as Map<String, dynamic>;
      expect(status["step_missing"], StepMissingEnum.accounts.name);
    } );

    test( 'should not touch the user status after the register', () async {
      // Arrange
      when(() => repo.updateUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.updateUserCategories([buildCategory()], user: buildUser());

      // Assert
      expect(result.isRight(), isTrue);
      final status = verify(() => repo.updateUserCategories(any(), userStatus: captureAny(named: "userStatus"))).captured.single;
      expect(status, isNull);
    } );
  } );

  group( 'CategoryUseCase single category', () {
    test( 'should create the category with the user currency when it has none', () async {
      // Arrange
      when(() => repo.createUserCategory(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.createUserCategory(buildCategory(coin: null, valueLimit: 1999));

      // Assert
      expect(result.isRight(), isTrue);
      final json = verify(() => repo.createUserCategory(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["coin_acronym"], "BRL");
      expect(json["value_limit"], 1999);
      expect(json.containsKey("created_at"), isTrue);
    } );

    test( 'should update the category values in minor units', () async {
      // Arrange
      when(() => repo.updateUserCategory(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.updateUserCategory(buildCategory(valueSpent: 500));

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      final json = verify(() => repo.updateUserCategory(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["value_spent"], 500);
      expect(json.containsKey("updated_at"), isTrue);
    } );
  } );
}
