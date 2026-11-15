import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/enums/category_type_enum.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/session.dart';

part 'category_form_state.dart';

/// Creates one category at a time, or edits the monthly limit of an existing one.
/// Name, kind, currency and icon are fixed after the creation.
@injectable
class CategoryFormCubit extends Cubit<CategoryFormState> {
  final CategoryUseCase _categoryUseCase;
  final CoinUseCase _coinUseCase;
  CategoryFormCubit( this._categoryUseCase, this._coinUseCase ) : super(const CategoryFormInitialState());

  final TextEditingController nameController = TextEditingController();

  /// Controllers replaced by a currency change; disposed only when the cubit closes, because the
  /// field may still hold them until the next frame.
  final List<MoneyMaskedTextController> _limitControllers = [];

  CategoryEntity? _category;
  List<String> _takenNames = const [];
  int _errorId = 0;

  bool get isUpdating => _category != null;

  @override
  void emit( CategoryFormState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// [category] null creates a new one. [categoryName] is the name shown in the edition (default
  /// categories store an i18n key) and [takenNames] the names already shown in the month.
  Future<void> load({ CategoryEntity? category, String categoryName = "", List<String> takenNames = const [] }) async {
    _category = category;
    _takenNames = takenNames;
    emit(const CategoryFormLoadingState());

    if ( category != null ) {
      nameController.text = categoryName;
      final coin = _coinOf(category);
      return emit(
        CategoryFormReadyState(
          coins: [coin],
          coin: coin,
          icon: category.icon,
          type: CategoryTypeEnum.of(category),
          limitController: _limitController(coin, category.valueLimit),
          isUpdating: true,
        ),
      );
    }

    final ( coinsResponse, defaultsResponse ) = await (
      _coinUseCase.getCoins(),
      _categoryUseCase.getDefaultCategories(),
    ).wait;

    String? failureMessage;

    final coins = coinsResponse.fold(
      ( failure ) {
        failureMessage = failure.message;
        return [_userCoin()];
      },
      // The repo returns a List<CoinModel>: copied so that firstWhere's orElse (and the state) accept any CoinEntity.
      ( coins ) => coins.isEmpty ? [_userCoin()] : List<CoinEntity>.of(coins),
    );

    final icons = defaultsResponse.fold(
      ( failure ) {
        failureMessage ??= failure.message;
        return <IconEntity>[];
      },
      _distinctIcons,
    );

    final coin = coins.firstWhere(
      (coin) => coin.acronym == Session.user.coinAcronym,
      orElse: () => coins.first,
    );

    final ready = CategoryFormReadyState(
      coins: coins,
      icons: icons,
      coin: coin,
      icon: icons.isEmpty ? null : icons.first,
      type: CategoryTypeEnum.essential,
      limitController: _limitController(coin, 0),
    );

    final message = failureMessage;
    if ( message != null ) {
      return _fail(message, ready);
    }

    emit(ready);
  }

  void selectType( CategoryTypeEnum type ) {
    final current = state;
    if ( current is! CategoryFormReadyState || current.isUpdating ) {
      return;
    }

    emit(current.copyWith(type: type));
  }

  void selectIcon( IconEntity icon ) {
    final current = state;
    if ( current is! CategoryFormReadyState || current.isUpdating ) {
      return;
    }

    emit(current.copyWith(icon: icon));
  }

  /// The currency of an existing category cannot be changed (it may already have expenses).
  void selectCoin( CoinEntity coin ) {
    final current = state;
    if ( current is! CategoryFormReadyState || current.isUpdating ) {
      return;
    }

    final value = Session.coinFormatter.maskToInt(
      current.limitController.text,
      thousandSeparator: current.coin.thousandSeparator,
      decimalSeparator: current.coin.decimalSeparator,
    );
    emit(current.copyWith(coin: coin, limitController: _limitController(coin, value)));
  }

  /// i18n key of the problem with the name, or null when it is valid (the name is fixed in the edition).
  String? validateName( String value ) {
    if ( isUpdating ) {
      return null;
    }

    return _categoryUseCase.validateName(value, takenNames: _takenNames);
  }

  /// The form must be validated by the UI before calling this method.
  Future<void> save() async {
    final current = state;
    if ( current is! CategoryFormReadyState || current.isSaving ) {
      return;
    }

    // The masked field never goes above the ceiling (CoinFormatter.maxAmountInCents).
    final valueLimit = Session.coinFormatter.maskToInt(
      current.limitController.text,
      thousandSeparator: current.coin.thousandSeparator,
      decimalSeparator: current.coin.decimalSeparator,
    );

    emit(current.copyWith(isSaving: true));

    final category = _category;
    if ( category != null ) {
      final response = await _categoryUseCase.updateUserCategory(category.copyWith(valueLimit: valueLimit));
      return response.fold(
        ( failure ) => _fail(failure.message, current),
        ( _ ) => emit(const CategoryFormSuccessState("toast.success.category_updated")),
      );
    }

    final newCategory = CategoryEntity.create(
      name: nameController.text.trim(),
      icon: current.icon,
      isRevenue: current.type.isRevenue,
      isEssentialExpense: current.type.isEssentialExpense,
      valueLimit: valueLimit,
      coin: current.coin,
    );

    final response = await _categoryUseCase.createUserCategory(newCategory, takenNames: _takenNames);
    response.fold(
      ( failure ) => _fail(failure.message, current),
      ( _ ) => emit(const CategoryFormSuccessState("toast.success.category_created")),
    );
  }

  Future<void> delete() async {
    final current = state;
    final category = _category;
    if ( current is! CategoryFormReadyState || category == null || current.isSaving ) {
      return;
    }

    emit(current.copyWith(isSaving: true));

    final response = await _categoryUseCase.deleteUserCategory(category);
    response.fold(
      ( failure ) => _fail(failure.message, current),
      ( _ ) => emit(const CategoryFormSuccessState("toast.success.category_deleted")),
    );
  }

  /// Shows [message] (see [CategoryFormErrorState]) and goes back to the form.
  void _fail( String message, CategoryFormReadyState form ) {
    emit(CategoryFormErrorState(message: message, id: _errorId++));
    emit(form.copyWith(isSaving: false));
  }

  MoneyMaskedTextController _limitController( CoinEntity coin, int valueInCents ) {
    final controller = Session.fieldsFormatter.moneyController(
      Session.coinFormatter.intToDouble(valueInCents),
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      precision: coin.decimalPlaces,
    );
    _limitControllers.add(controller);
    return controller;
  }

  /// Icons offered for a new category: the ones of the default categories, without repetition.
  List<IconEntity> _distinctIcons( List<CategoryEntity> categories ) {
    final icons = <IconEntity>[];
    for ( final category in categories ) {
      final icon = category.icon;
      if ( icon != null && !icons.contains(icon) ) {
        icons.add(icon);
      }
    }

    return icons;
  }

  /// The currency is identified by the ISO code, never by the symbol.
  CoinEntity _coinOf( CategoryEntity category ) {
    if ( !category.hasOwnCoin ) {
      return _userCoin();
    }

    return CoinEntity(
      name: "coins.${category.coinAcronym}",
      acronym: category.coinAcronym ?? "",
      symbol: category.coinSymbol,
      thousandSeparator: category.thousandSeparator,
      decimalSeparator: category.decimalSeparator,
      decimalPlaces: category.decimalPlaces,
    );
  }

  CoinEntity _userCoin() {
    final user = Session.user;
    if ( user.coinAcronym.trim().isEmpty ) {
      return const CoinEntity.defaultBrl();
    }

    return CoinEntity(
      name: "coins.${user.coinAcronym}",
      acronym: user.coinAcronym,
      symbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
    );
  }

  @override
  Future<void> close() {
    nameController.dispose();
    for ( final controller in _limitControllers ) {
      controller.dispose();
    }

    return super.close();
  }

}
