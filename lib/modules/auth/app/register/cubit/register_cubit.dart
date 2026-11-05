import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:ithring_vest/session.dart';

part 'register_state.dart';

@injectable
class RegisterCubit extends Cubit<RegisterState> {
  final CategoryUseCase _categoryUseCase;
  final AuthUseCase _authUseCase;
  final CoinUseCase _coinUseCase;
  final UserUseCase _userUseCase;
  final UserMobx _userMobx;
  RegisterCubit(
    this._categoryUseCase,
    this._authUseCase,
    this._coinUseCase,
    this._userUseCase,
    this._userMobx,
  ) : super(RegisterCredentialState()) {
    _getInitialData();
  }

  final List<CoinEntity> coins = [];
  int _messageId = 0;

  UserEntity get _user => _userMobx.user;

  @override
  void emit( RegisterState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// Shows a one-shot message (see [RegisterMessageState]) and goes to [next].
  void _notify( String message, RegisterState next, { bool isError = true }) {
    emit(RegisterMessageState(message: message, id: _messageId++, isError: isError));
    emit(next);
  }

  Future<void> _getInitialData() async {
    final step = _user.stepMissing.trim();
    if ( _user.id.trim().isEmpty || step.isEmpty ) {
      emit(RegisterLoadingState());
      await _getCoins();
      return emit(RegisterCredentialState(coins: List.of(coins), defaultCoin: _defaultCoin()));
    }

    emit(RegisterLoadingState());

    if ( step == StepMissingEnum.categories.name ) {
      return _getDefaultCategories();
    }

    if ( step == StepMissingEnum.categoriesSelected.name ) {
      await _getCoins();
      return _getUserCategories();
    }

    if ( step == StepMissingEnum.accounts.name ) {
      return emit(RegisterAccountsState());
    }

    if ( step == StepMissingEnum.creditCard.name ) {
      return emit(RegisterCardState());
    }
  }

  Future<void> _getCoins() async {
    if ( coins.isNotEmpty ) {
      return;
    }

    final result = await _coinUseCase.getCoins();
    result.fold(
      ( failure ) => coins.add(const CoinEntity.defaultBrl()),
      coins.addAll,
    );
  }

  CoinEntity _defaultCoin() {
    return coins.firstWhere(
      (coin) => coin.acronym == const CoinEntity.defaultBrl().acronym,
      orElse: () => coins.isNotEmpty ? coins.first : const CoinEntity.defaultBrl(),
    );
  }

  Future<void> _getDefaultCategories() async {
    final result = await _categoryUseCase.getDefaultCategories();
    result.fold(
      ( failure ) => _notify("toast.error.categories_not_loaded", const RegisterCategoriesState(categories: [])),
      ( categories ) => emit(RegisterCategoriesState(categories: categories)),
    );
  }

  Future<void> _getUserCategories() async {
    final result = await _categoryUseCase.getUserCategories();
    result.fold(
      ( failure ) => _notify("toast.error.categories_not_loaded", RegisterCategoriesSelectedState(coins: List.of(coins))),
      ( categories ) {
        emit(
          RegisterCategoriesSelectedState(
            controllers: _manageCategoriesController(categories),
            categories: categories,
            coins: List.of(coins),
          ),
        );
      },
    );
  }

  void selectCoin( CoinEntity coin, { CategoryEntity? category }) {
    final currentState = state;
    if ( currentState is RegisterCredentialState ) {
      return emit(currentState.copyWith(defaultCoin: coin));
    }

    if ( currentState is RegisterCategoriesSelectedState && category != null ) {
      final updatedCategory = category.copyWith(coin: coin);
      final categories = List<CategoryEntity>.from(currentState.categories);

      final index = categories.indexWhere((item) => item.id == updatedCategory.id);
      if ( !index.isNegative ) {
        categories[index] = updatedCategory;
      }

      return emit(
        currentState.copyWith(
          controllers: _manageCategoriesController(categories),
          categories: categories,
        ),
      );
    }
  }

  /// ***********************
  /// CRIAÇÃO DO USUÁRIO
  /// ***********************

  void togglePwdVisibility() {
    final currentState = state;
    if ( currentState is RegisterCredentialState ) {
      emit(currentState.copyWith(obscurePassword: !currentState.obscurePassword));
    }
  }

  void toggleConfirmPwdVisibility() {
    final currentState = state;
    if ( currentState is RegisterCredentialState ) {
      emit(currentState.copyWith(obscureConfirmPassword: !currentState.obscureConfirmPassword));
    }
  }

  Future<void> validateCredentialsFields() async {
    final currentState = state;
    if ( currentState is! RegisterCredentialState ) {
      return;
    }

    if ( !( currentState.formKey.currentState?.validate() ?? false ) ) {
      return _notify("toast.error.invalid_fields_red_validations", currentState);
    }

    emit(RegisterLoadingState());

    final user = UserEntity.register(
      currentState.nameController.text.trim(),
      currentState.emailController.text.trim(),
      currentState.defaultCoin,
    );

    final response = await _authUseCase.registerUserWithEmail(user, currentState.passwordController.text);
    await response.fold(
      // Keeps the typed data and the coins list so the user can fix and retry.
      ( failure ) async => _notify(failure.message, currentState),
      ( user ) async {
        _userMobx.setUser(user);
        currentState.dispose();
        emit(RegisterMessageState(message: "toast.success.user_created", id: _messageId++, isError: false));
        await _getDefaultCategories();
      },
    );
  }

  /// ***********************
  /// SELEÇÃO DAS CATEGORIAS PRINCIPAIS
  /// ***********************

  void toggleCategorySelection( CategoryEntity category ) {
    final currentState = state;
    if ( currentState is RegisterCategoriesState ) {
      final updatedCategory = category.copyWith(isSelected: !category.isSelected);

      final categories = List<CategoryEntity>.from(currentState.categories);
      final selectedCategoryIndex = categories.indexWhere((element) => element.id == updatedCategory.id);
      if ( !selectedCategoryIndex.isNegative ) {
        categories[selectedCategoryIndex] = updatedCategory;
      }

      emit(currentState.copyWith(categories: categories));
    }
  }

  Future<void> validateCategoriesSelection() async {
    final currentState = state;
    if ( currentState is! RegisterCategoriesState ) {
      return;
    }

    final hasRevenue = currentState.categories.any((category) => category.isRevenue && category.isSelected);
    final hasEssential = currentState.categories.any((category) => category.isEssentialExpense && category.isSelected);
    if ( !hasRevenue || !hasEssential ) {
      return _notify("toast.error.categories", currentState);
    }

    emit(RegisterLoadingState());

    final selectedCategories = currentState.categories.where((category) => category.isSelected).toList();

    final response = await _categoryUseCase.createUserCategories(selectedCategories, user: _user);
    await response.fold(
      ( failure ) async => _notify(failure.message, currentState),
      ( categories ) async {
        _userMobx.advanceRegisterStep();
        await _getCoins();
        _notify(
          "toast.success.categories_created",
          RegisterCategoriesSelectedState(
            controllers: _manageCategoriesController(categories),
            categories: categories,
            coins: List.of(coins),
          ),
          isError: false,
        );
      },
    );
  }

  /// ***********************
  /// ATUALIZAÇÃO DO VALOR LIMITE DAS CATEGORIAS
  /// ***********************

  void toggleDefaultCoinUpdSelectedCategory( CategoryEntity category ) {
    final currentState = state;
    if ( currentState is RegisterCategoriesSelectedState ) {
      final updatedCategory = category.copyWith(isDefaultCoin: !category.isDefaultCoin, coin: currentState.getDefaultCoin());

      final categories = List<CategoryEntity>.from(currentState.categories);
      final selectedCategoryIndex = categories.indexWhere((element) => element.id == updatedCategory.id);
      if ( !selectedCategoryIndex.isNegative ) {
        categories[selectedCategoryIndex] = updatedCategory;
      }

      emit(
        currentState.copyWith(
          controllers: _manageCategoriesController(categories),
          categories: categories,
        ),
      );
    }
  }

  void updateValueLimitCategory( String categoryId, String newValueLimit ) {
    final currentState = state;
    if ( currentState is RegisterCategoriesSelectedState ) {

      final updatedCategories = currentState.categories.map((category) {
        if ( category.id != categoryId ) {
          return category;
        }

        // Parsed with the category currency separators (falls back to the user's currency).
        final hasOwnCoin = category.thousandSeparator.trim().isNotEmpty || category.decimalSeparator.trim().isNotEmpty;
        final thousandSeparator = hasOwnCoin ? category.thousandSeparator : Session.user.thousandSeparator;
        final decimalSeparator = hasOwnCoin ? category.decimalSeparator : Session.user.decimalSeparator;

        // Above the ceiling the form validator shows the message; keep the last valid limit meanwhile.
        if ( Session.coinFormatter.exceedsMaxAmount(newValueLimit, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator) ) {
          return category;
        }

        return category.copyWith(
          valueLimit: Session.coinFormatter.maskToInt(
            newValueLimit,
            thousandSeparator: thousandSeparator,
            decimalSeparator: decimalSeparator,
          ),
        );
      }).toList();

      // Controllers are kept: recreating them while the user types would reset the cursor.
      emit(currentState.copyWith(categories: updatedCategories));
    }
  }

  Map<String, MoneyMaskedTextController> _manageCategoriesController( List<CategoryEntity> categories ) {
    final Map<String, MoneyMaskedTextController> controllers = {};

    for ( final category in categories ) {
      controllers[category.id] = Session.fieldsFormatter.moneyController(
        Session.coinFormatter.intToDouble(category.valueLimit),
        leftSymbol: category.coinSymbol.trim().isEmpty ? null : category.coinSymbol,
        thousandSeparator: category.thousandSeparator.trim().isEmpty ? null : category.thousandSeparator,
        decimalSeparator: category.decimalSeparator.trim().isEmpty ? null : category.decimalSeparator,
        precision: category.decimalPlaces,
      );
    }

    return controllers;
  }

  /// ***********************
  /// ATUALIZACAO DAS CATEGORIAS
  /// ***********************

  /// The form must be validated by the UI before calling this method.
  Future<void> validateUpdSelectedCategories() async {
    final currentState = state;
    if ( currentState is! RegisterCategoriesSelectedState ) {
      return;
    }

    emit(RegisterLoadingState());

    final response = await _categoryUseCase.updateUserCategories(currentState.categories, user: _user);
    response.fold(
      ( failure ) => _notify(failure.message, currentState),
      ( _ ) {
        _userMobx.advanceRegisterStep();
        currentState.dispose();
        _notify("toast.success.categories_updated", RegisterAccountsState(), isError: false);
      },
    );
  }

  /// ***********************
  /// CONTA E CARTÃO (salvos pelas stores)
  /// ***********************

  /// Called by the page after the account store saved the account (and the register step).
  void onAccountCreated() {
    _userMobx.advanceRegisterStep();
    emit(RegisterCardState());
  }

  /// Called by the page after the card store saved the card (and finished the register).
  void onCardCreated() {
    _userMobx.advanceRegisterStep();
    emit(RegisterFinishedState());
  }

  Future<void> skipCreditCard() async {
    final currentState = state;
    emit(RegisterLoadingState());

    final response = await _userUseCase.finishRegister(_user);
    response.fold(
      ( failure ) => _notify(failure.message, currentState),
      ( user ) {
        _userMobx.setUser(user);
        _notify("toast.success.card_skipped", RegisterFinishedState(), isError: false);
      },
    );
  }

}
