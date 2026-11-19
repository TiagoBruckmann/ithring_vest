import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockCategoryRepo repo;
  late CategoryUseCase useCase;

  setUpAll( () {
    registerFallbackValue(<CategoryEntity>[]);
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(buildCategory());
  } );

  setUp( () {
    Session.user = buildUser();
    repo = MockCategoryRepo();
    useCase = CategoryUseCase(repo, FixedClock(DateTime(2026, 1, 31, 23, 59)));
  } );

  group( 'CategoryUseCase.currentMonthKey', () {
    test( 'should be the local budget month of the clock', () {
      // Assert
      expect(useCase.currentMonthKey, "2026-01");
    } );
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

  group( 'CategoryUseCase.validateName', () {
    test( 'should accept a name between 3 and 50 characters that is not taken', () {
      expect(useCase.validateName("  Mercado  ", takenNames: ["Moradia"]), isNull);
      expect(useCase.validateName("abc"), isNull);
      expect(useCase.validateName("a" * 50), isNull);
    } );

    test( 'should reject an empty, too short or too long name', () {
      expect(useCase.validateName("   "), "validations.invalid.category_name");
      expect(useCase.validateName(" ab "), "validations.invalid.category_name");
      expect(useCase.validateName("a" * 51), "validations.invalid.category_name");
    } );

    test( 'should reject a name already shown in the month, ignoring case and spaces', () {
      expect(useCase.validateName("moradia", takenNames: [" Moradia "]), "validations.invalid.category_name_taken");
    } );
  } );

  group( 'CategoryUseCase.createUserCategory', () {
    final newCategory = CategoryEntity.create(
      name: "Mercado",
      icon: testIcon,
      isRevenue: false,
      isEssentialExpense: true,
      valueLimit: 1999,
      coin: usd,
    );

    test( 'should create the category with its own currency and nothing spent', () async {
      // Arrange
      when(() => repo.createUserCategory(any())).thenAnswer((invocation) async => right(invocation.positionalArguments.first as CategoryEntity));

      // Act
      final result = await useCase.createUserCategory(newCategory, takenNames: ["Moradia"]);

      // Assert
      expect(result.isRight(), isTrue);
      final saved = verify(() => repo.createUserCategory(captureAny())).captured.single as CategoryEntity;
      expect(saved.coinAcronym, "USD");
      expect(saved.valueLimit, 1999);
      expect(saved.valueSpent, 0);
      expect(saved.icon, testIcon);
    } );

    test( 'should not create a category with a name already used in the month', () async {
      // Act
      final result = await useCase.createUserCategory(newCategory, takenNames: ["MERCADO"]);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.category_name_taken"));
      verifyNever(() => repo.createUserCategory(any()));
    } );

    test( 'should not create a category without a valid name', () async {
      // Act
      final result = await useCase.createUserCategory(CategoryEntity.create(name: "ab", icon: null, isRevenue: true, isEssentialExpense: false, valueLimit: 100, coin: brl));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.category_name"));
      verifyNever(() => repo.createUserCategory(any()));
    } );

    test( 'should not create a category without a monthly limit', () async {
      // Act
      final result = await useCase.createUserCategory(CategoryEntity.create(name: "Mercado", icon: null, isRevenue: false, isEssentialExpense: false, valueLimit: 0, coin: brl));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.value_limit_category"));
      verifyNever(() => repo.createUserCategory(any()));
    } );
  } );

  group( 'CategoryUseCase.updateUserCategory', () {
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

    test( 'should not save a monthly limit of zero', () async {
      // Act
      final result = await useCase.updateUserCategory(buildCategory(valueLimit: 0));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("validations.invalid.value_limit_category"));
      verifyNever(() => repo.updateUserCategory(any()));
    } );
  } );

  group( 'CategoryUseCase.deleteUserCategory', () {
    test( 'should delete a category without expenses in the month', () async {
      // Arrange
      when(() => repo.deleteUserCategory(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.deleteUserCategory(buildCategory(id: "house", valueSpent: 0));

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.deleteUserCategory("house")).called(1);
    } );

    for ( final spent in [1, -1] ) {
      test( 'should not delete a category with spent value $spent', () async {
        // Act
        final result = await useCase.deleteUserCategory(buildCategory(valueSpent: spent));

        // Assert
        expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.category_with_expense"));
        verifyNever(() => repo.deleteUserCategory(any()));
      } );
    }
  } );
}
