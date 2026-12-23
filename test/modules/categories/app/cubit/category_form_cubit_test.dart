import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/model/coin_model.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/category_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/categories/app/cubit/category_form_cubit.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockCategoryUseCase categoryUseCase;
  late MockCoinUseCase coinUseCase;

  /// USD category with R$ 500,00 of limit and nothing spent.
  final usdCategory = buildCategory(id: "travel", isEssentialExpense: false, valueSpent: 0, coin: usd);

  setUpAll( () {
    registerFallbackValue(buildCategory());
  } );

  setUp( () {
    Session.user = buildUser();
    categoryUseCase = MockCategoryUseCase();
    coinUseCase = MockCoinUseCase();
    when(() => coinUseCase.getCoins()).thenAnswer((_) async => right(sampleCoins));
    when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right(sampleDefaultCategories()));
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  CategoryFormCubit build() => CategoryFormCubit(categoryUseCase, coinUseCase);

  /// Ready state of a new category, with the user currency (BRL) and the first default icon.
  Future<CategoryFormCubit> loaded( { List<String> takenNames = const [] } ) async {
    final cubit = build();
    await cubit.load(takenNames: takenNames);
    return cubit;
  }

  Future<CategoryFormCubit> loadedForEdition( CategoryEntity category ) async {
    final cubit = build();
    await cubit.load(category: category, categoryName: "Viagem");
    return cubit;
  }

  CategoryFormReadyState ready( CategoryFormCubit cubit ) => cubit.state as CategoryFormReadyState;

  TypeMatcher<CategoryFormReadyState> isReady( { bool isSaving = false } ) {
    return isA<CategoryFormReadyState>().having((state) => state.isSaving, "isSaving", isSaving);
  }

  group( 'CategoryFormCubit.load (new category)', () {
    test( 'should start in the initial state', () {
      expect(build().state, const CategoryFormInitialState());
    } );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Loading, Ready] with the coins, the distinct default icons and the user currency',
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        isA<CategoryFormReadyState>()
          .having((state) => state.coins, "coins", sampleCoins)
          .having((state) => state.icons, "icons", [materialIcon(Icons.payments), materialIcon(Icons.home), materialIcon(Icons.celebration)])
          .having((state) => state.icon, "icon", materialIcon(Icons.payments))
          .having((state) => state.coin, "coin", brl)
          .having((state) => state.type, "type", CategoryTypeEnum.essential)
          .having((state) => state.isUpdating, "isUpdating", isFalse)
          .having((state) => state.limitController.text, "limit", "R\$ 0,00"),
      ],
      verify: ( cubit ) => expect(cubit.isUpdating, isFalse),
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'falls back to the user currency when there are no coins and starts without icon when there are no icons',
      setUp: () {
        when(() => coinUseCase.getCoins()).thenAnswer((_) async => right(<CoinEntity>[]));
        when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right(<CategoryEntity>[]));
      },
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        isA<CategoryFormReadyState>()
          .having((state) => state.coins.single.acronym, "coin", "BRL")
          .having((state) => state.icons, "icons", isEmpty)
          .having((state) => state.icon, "icon", isNull),
      ],
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'accepts the List<CoinModel> returned by the repo and falls back to the first coin without the user currency',
      setUp: () {
        final models = <CoinModel>[
          CoinModel(name: usd.name, acronym: usd.acronym, symbol: usd.symbol, thousandSeparator: usd.thousandSeparator, decimalSeparator: usd.decimalSeparator, decimalPlaces: usd.decimalPlaces),
        ];
        when(() => coinUseCase.getCoins()).thenAnswer((_) async => right(models));
      },
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        isA<CategoryFormReadyState>()
          .having((state) => state.coin.acronym, "coin", "USD")
          .having((state) => state.coins, "coins", isA<List<CoinEntity>>()),
      ],
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'shows the coins failure and keeps the form with the user currency',
      setUp: () => when(() => coinUseCase.getCoins()).thenAnswer((_) async => left(ServerFailure("toast.error.server"))),
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        const CategoryFormErrorState(message: "toast.error.server", id: 0),
        isA<CategoryFormReadyState>()
          .having((state) => state.coins.single.acronym, "coin", "BRL")
          .having((state) => state.icons, "icons", hasLength(3)),
      ],
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'shows the default categories failure and keeps the form without icons',
      setUp: () => when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.categories_not_loaded"))),
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        const CategoryFormErrorState(message: "toast.error.categories_not_loaded", id: 0),
        isA<CategoryFormReadyState>().having((state) => state.icons, "icons", isEmpty),
      ],
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'shows only the first failure when both loads fail, with BRL when the user has no currency',
      setUp: () {
        Session.user = UserEntity.empty();
        when(() => coinUseCase.getCoins()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
        when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      },
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const CategoryFormLoadingState(),
        const CategoryFormErrorState(message: "toast.error.server", id: 0),
        isA<CategoryFormReadyState>().having((state) => state.coin, "coin", brl),
      ],
    );
  } );

  group( 'CategoryFormCubit.load (edition)', () {
    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits the category values without loading coins or icons',
      build: build,
      act: ( cubit ) => cubit.load(category: usdCategory, categoryName: "Viagem"),
      expect: () => [
        const CategoryFormLoadingState(),
        isA<CategoryFormReadyState>()
          .having((state) => state.isUpdating, "isUpdating", isTrue)
          .having((state) => state.coin.acronym, "coin", "USD")
          .having((state) => state.coin.name, "coin name", "coins.USD")
          .having((state) => state.coins, "coins", hasLength(1))
          .having((state) => state.icon, "icon", testIcon)
          .having((state) => state.type, "type", CategoryTypeEnum.nonEssential)
          .having((state) => state.limitController.text, "limit", "\$ 500.00"),
      ],
      verify: ( cubit ) {
        expect(cubit.isUpdating, isTrue);
        expect(cubit.nameController.text, "Viagem");
        verifyNever(() => coinUseCase.getCoins());
        verifyNever(() => categoryUseCase.getDefaultCategories());
      },
    );

    test( 'should use the user currency for a category without its own currency', () async {
      // Act
      final cubit = await loadedForEdition(buildCategory(coin: null));

      // Assert
      expect(ready(cubit).coin.acronym, "BRL");
      expect(ready(cubit).limitController.text, "R\$ 500,00");
      await cubit.close();
    } );
  } );

  group( 'CategoryFormCubit selections', () {
    test( 'should change the type and the icon of a new category', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      cubit.selectType(CategoryTypeEnum.revenue);
      cubit.selectIcon(materialIcon(Icons.home));

      // Assert
      expect(ready(cubit).type, CategoryTypeEnum.revenue);
      expect(ready(cubit).icon, materialIcon(Icons.home));
      await cubit.close();
    } );

    test( 'should keep the limit when the currency changes, with the new currency mask', () async {
      // Arrange
      final cubit = await loaded();
      ready(cubit).limitController.updateValue(1234.5);
      final previous = ready(cubit).limitController;

      // Act
      cubit.selectCoin(usd);

      // Assert
      expect(ready(cubit).coin, usd);
      expect(ready(cubit).limitController, isNot(same(previous)));
      expect(ready(cubit).limitController.text, "\$ 1,234.50");
      await cubit.close();
    } );

    test( 'should ignore the selections in the edition', () async {
      // Arrange
      final cubit = await loadedForEdition(usdCategory);
      final before = ready(cubit);

      // Act
      cubit.selectType(CategoryTypeEnum.revenue);
      cubit.selectIcon(materialIcon(Icons.home));
      cubit.selectCoin(brl);

      // Assert
      expect(cubit.state, same(before));
      await cubit.close();
    } );

    test( 'should ignore the selections before the form is ready', () async {
      // Arrange
      final cubit = build();

      // Act
      cubit.selectType(CategoryTypeEnum.revenue);
      cubit.selectIcon(testIcon);
      cubit.selectCoin(usd);

      // Assert
      expect(cubit.state, const CategoryFormInitialState());
      await cubit.close();
    } );
  } );

  group( 'CategoryFormCubit.validateName', () {
    test( 'should validate a new name against the names shown in the month', () async {
      // Arrange
      when(() => categoryUseCase.validateName(any(), takenNames: any(named: "takenNames"))).thenReturn("validations.invalid.category_name_taken");
      final cubit = await loaded(takenNames: ["Moradia"]);

      // Act
      final result = cubit.validateName("moradia");

      // Assert
      expect(result, "validations.invalid.category_name_taken");
      verify(() => categoryUseCase.validateName("moradia", takenNames: ["Moradia"])).called(1);
      await cubit.close();
    } );

    test( 'should not validate the name in the edition (it is fixed)', () async {
      // Arrange
      final cubit = await loadedForEdition(usdCategory);

      // Act / Assert
      expect(cubit.validateName(""), isNull);
      verifyNever(() => categoryUseCase.validateName(any(), takenNames: any(named: "takenNames")));
      await cubit.close();
    } );
  } );

  group( 'CategoryFormCubit.save (new category)', () {
    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Success] and creates the category with the form values',
      setUp: () => when(() => categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames"))).thenAnswer((_) async => right(buildCategory())),
      build: build,
      act: ( cubit ) async {
        await cubit.load(takenNames: ["Moradia"]);
        cubit.nameController.text = "  Mercado  ";
        cubit.selectType(CategoryTypeEnum.nonEssential);
        cubit.selectCoin(usd);
        cubit.selectIcon(materialIcon(Icons.home));
        ready(cubit).limitController.updateValue(19.99);
        await cubit.save();
      },
      skip: 5,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormSuccessState("toast.success.category_created"),
      ],
      verify: ( _ ) {
        final captured = verify(() => categoryUseCase.createUserCategory(captureAny(), takenNames: captureAny(named: "takenNames"))).captured;
        final category = captured.first as CategoryEntity;
        expect(category.id, isEmpty);
        expect(category.name, "Mercado");
        expect(category.valueLimit, 1999);
        expect(category.valueSpent, 0);
        expect(category.coinAcronym, "USD");
        expect(category.icon, materialIcon(Icons.home));
        expect(category.isRevenue, isFalse);
        expect(category.isEssentialExpense, isFalse);
        expect(captured.last, ["Moradia"]);
      },
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Error, Ready] when the creation fails',
      setUp: () => when(() => categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames"))).thenAnswer((_) async => left(BusinessRuleFailure("validations.invalid.category_name_taken"))),
      build: build,
      act: ( cubit ) async {
        await cubit.load();
        await cubit.save();
      },
      skip: 2,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormErrorState(message: "validations.invalid.category_name_taken", id: 0),
        isReady(),
      ],
    );

    test( 'should not save before the form is ready or while it is saving', () async {
      // Arrange
      final cubit = build();

      // Act
      await cubit.save();
      await cubit.load();
      cubit.emit(ready(cubit).copyWith(isSaving: true));
      await cubit.save();

      // Assert
      verifyNever(() => categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames")));
      await cubit.close();
    } );
  } );

  group( 'CategoryFormCubit.save (edition)', () {
    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Success] and updates only the monthly limit',
      setUp: () => when(() => categoryUseCase.updateUserCategory(any())).thenAnswer((_) async => right(null)),
      build: build,
      act: ( cubit ) async {
        await cubit.load(category: usdCategory, categoryName: "Viagem");
        ready(cubit).limitController.updateValue(750.25);
        await cubit.save();
      },
      skip: 2,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormSuccessState("toast.success.category_updated"),
      ],
      verify: ( _ ) {
        final category = verify(() => categoryUseCase.updateUserCategory(captureAny())).captured.single as CategoryEntity;
        expect(category, usdCategory.copyWith(valueLimit: 75025));
      },
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Error, Ready] when the update fails',
      setUp: () => when(() => categoryUseCase.updateUserCategory(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server"))),
      build: build,
      act: ( cubit ) async {
        await cubit.load(category: usdCategory, categoryName: "Viagem");
        await cubit.save();
      },
      skip: 2,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormErrorState(message: "toast.error.server", id: 0),
        isReady(),
      ],
    );
  } );

  group( 'CategoryFormCubit.delete', () {
    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Success] when the category is deleted',
      setUp: () => when(() => categoryUseCase.deleteUserCategory(any())).thenAnswer((_) async => right(null)),
      build: build,
      act: ( cubit ) async {
        await cubit.load(category: usdCategory, categoryName: "Viagem");
        await cubit.delete();
      },
      skip: 2,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormSuccessState("toast.success.category_deleted"),
      ],
      verify: ( _ ) => verify(() => categoryUseCase.deleteUserCategory(usdCategory)).called(1),
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'emits [Saving, Error, Ready] when the category has expenses',
      setUp: () => when(() => categoryUseCase.deleteUserCategory(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.category_with_expense"))),
      build: build,
      act: ( cubit ) async {
        await cubit.load(category: usdCategory, categoryName: "Viagem");
        await cubit.delete();
      },
      skip: 2,
      expect: () => [
        isReady(isSaving: true),
        const CategoryFormErrorState(message: "toast.error.category_with_expense", id: 0),
        isReady(),
      ],
    );

    test( 'should not delete a new category, before the form is ready or while it is saving', () async {
      // Arrange
      final cubit = build();
      final editing = build();

      // Act
      await cubit.delete();
      await cubit.load();
      await cubit.delete();
      await editing.load(category: usdCategory);
      editing.emit(ready(editing).copyWith(isSaving: true));
      await editing.delete();

      // Assert
      verifyNever(() => categoryUseCase.deleteUserCategory(any()));
      await cubit.close();
      await editing.close();
    } );
  } );

  group( 'CategoryFormCubit.close', () {
    test( 'should not emit after closed', () async {
      // Arrange
      final cubit = build();
      await cubit.close();

      // Act
      cubit.emit(const CategoryFormLoadingState());

      // Assert
      expect(cubit.state, const CategoryFormInitialState());
    } );
  } );

  group( 'CategoryFormState', () {
    test( 'should compare the states by their values', () {
      expect(const CategoryFormLoadingState(), const CategoryFormLoadingState());
      expect(const CategoryFormSuccessState("a"), isNot(const CategoryFormSuccessState("b")));
      expect(const CategoryFormErrorState(message: "a", id: 1), isNot(const CategoryFormErrorState(message: "a", id: 2)));
      expect(const CategoryFormInitialState().props, isEmpty);
    } );
  } );
}
