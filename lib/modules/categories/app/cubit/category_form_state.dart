part of 'category_form_cubit.dart';

abstract class CategoryFormState extends Equatable {
  const CategoryFormState();

  @override
  List<Object?> get props => [];
}

class CategoryFormInitialState extends CategoryFormState {
  const CategoryFormInitialState();
}

class CategoryFormLoadingState extends CategoryFormState {
  const CategoryFormLoadingState();
}

/// Form ready to be filled. [limitController] is recreated when the currency changes, because the
/// mask (symbol, separators and decimal places) belongs to the currency.
class CategoryFormReadyState extends CategoryFormState {
  final List<CoinEntity> coins;
  final List<IconEntity> icons;
  final CoinEntity coin;
  final IconEntity? icon;
  final CategoryTypeEnum type;
  final MoneyMaskedTextController limitController;
  final bool isUpdating;
  final bool isSaving;
  const CategoryFormReadyState({
    required this.coin,
    required this.type,
    required this.limitController,
    this.coins = const [],
    this.icons = const [],
    this.icon,
    this.isUpdating = false,
    this.isSaving = false,
  });

  CategoryFormReadyState copyWith({
    CoinEntity? coin,
    IconEntity? icon,
    CategoryTypeEnum? type,
    MoneyMaskedTextController? limitController,
    bool? isSaving,
  }) {
    return CategoryFormReadyState(
      coins: coins,
      icons: icons,
      coin: coin ?? this.coin,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      limitController: limitController ?? this.limitController,
      isUpdating: isUpdating,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [coins, icons, coin, icon, type, limitController, isUpdating, isSaving];
}

/// Category saved or deleted: the page refreshes the list and closes.
class CategoryFormSuccessState extends CategoryFormState {
  final String message;
  const CategoryFormSuccessState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot error shown by the page listener. The cubit emits the form state right after it.
class CategoryFormErrorState extends CategoryFormState {
  final String message;
  final int id;
  const CategoryFormErrorState({ required this.message, required this.id });

  @override
  List<Object?> get props => [message, id];
}
