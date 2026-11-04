import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../helpers/mocks.dart';

void main() {
  late MockCategoryUseCase categoryUseCase;
  late MockAuthUseCase authUseCase;
  late MockCoinUseCase coinUseCase;
  late MockUserUseCase userUseCase;
  late MockUserMobx userMobx;

  const revenue = CategoryEntity("salary", "default_categories.salary", null, true, false, 0, 0, 0, 2, isSelected: true);
  const essential = CategoryEntity("house", "default_categories.house", null, false, true, 0, 0, 0, 2, isSelected: true);

  setUpAll( () {
    registerFallbackValue(buildUser());
    registerFallbackValue(<CategoryEntity>[]);
  } );

  setUp( () {
    categoryUseCase = MockCategoryUseCase();
    authUseCase = MockAuthUseCase();
    coinUseCase = MockCoinUseCase();
    userUseCase = MockUserUseCase();
    userMobx = MockUserMobx();
    when(() => coinUseCase.getCoins()).thenAnswer((_) async => right([brl, usd]));
  } );

  RegisterCubit build() => RegisterCubit(categoryUseCase, authUseCase, coinUseCase, userUseCase, userMobx);

  group( 'RegisterCubit initial step', () {
    test( 'resumes the register at the accounts step saved for the user', () {
      when(() => userMobx.user).thenReturn(buildUser(stepMissing: StepMissingEnum.accounts.name, isRegisterFinished: false));

      expect(build().state, RegisterAccountsState());
    } );

    test( 'resumes the register at the credit card step saved for the user', () {
      when(() => userMobx.user).thenReturn(buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false));

      expect(build().state, RegisterCardState());
    } );
  } );

  group( 'RegisterCubit.validateCategoriesSelection', () {
    blocTest<RegisterCubit, RegisterState>(
      'advances the local register step after saving the categories',
      setUp: () {
        when(() => userMobx.user).thenReturn(buildUser(stepMissing: StepMissingEnum.categories.name, isRegisterFinished: false));
        when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right([revenue, essential]));
        when(() => categoryUseCase.createUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => right([revenue, essential]));
      },
      build: build,
      act: ( cubit ) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.validateCategoriesSelection();
      },
      skip: 1,
      expect: () => [
        RegisterLoadingState(),
        isA<RegisterMessageState>().having((state) => state.isError, "isError", isFalse),
        isA<RegisterCategoriesSelectedState>(),
      ],
      verify: ( _ ) => verify(() => userMobx.advanceRegisterStep()).called(1),
    );

    blocTest<RegisterCubit, RegisterState>(
      'keeps the selection and shows the error when saving fails',
      setUp: () {
        when(() => userMobx.user).thenReturn(buildUser(stepMissing: StepMissingEnum.categories.name, isRegisterFinished: false));
        when(() => categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right([revenue, essential]));
        when(() => categoryUseCase.createUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      },
      build: build,
      act: ( cubit ) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.validateCategoriesSelection();
      },
      skip: 1,
      expect: () => [
        RegisterLoadingState(),
        isA<RegisterMessageState>().having((state) => state.message, "message", "toast.error.server"),
        const RegisterCategoriesState(categories: [revenue, essential]),
      ],
      verify: ( _ ) => verifyNever(() => userMobx.advanceRegisterStep()),
    );
  } );

  group( 'RegisterCubit.skipCreditCard', () {
    blocTest<RegisterCubit, RegisterState>(
      'finishes the register in Firestore and locally before going to the dashboard',
      setUp: () {
        final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);
        when(() => userMobx.user).thenReturn(user);
        when(() => userUseCase.finishRegister(any())).thenAnswer((_) async => right(user.copyWith(stepMissing: "", isRegisterFinished: true)));
      },
      build: build,
      act: ( cubit ) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.skipCreditCard();
      },
      expect: () => [
        RegisterLoadingState(),
        isA<RegisterMessageState>(),
        RegisterFinishedState(),
      ],
      verify: ( _ ) => verify(() => userMobx.setUser(any())).called(1),
    );

    blocTest<RegisterCubit, RegisterState>(
      'stays on the credit card step when finishing the register fails',
      setUp: () {
        when(() => userMobx.user).thenReturn(buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false));
        when(() => userUseCase.finishRegister(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      },
      build: build,
      act: ( cubit ) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.skipCreditCard();
      },
      expect: () => [
        RegisterLoadingState(),
        isA<RegisterMessageState>(),
        RegisterCardState(),
      ],
      verify: ( _ ) => verifyNever(() => userMobx.setUser(any())),
    );
  } );
}
