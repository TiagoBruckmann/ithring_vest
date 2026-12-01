part of 'release_form_cubit.dart';

abstract class ReleaseFormState extends Equatable {
  const ReleaseFormState();

  @override
  List<Object?> get props => [];
}

class ReleaseFormInitialState extends ReleaseFormState {
  const ReleaseFormInitialState();
}

class ReleaseFormLoadingState extends ReleaseFormState {
  const ReleaseFormLoadingState();
}

/// Form ready to be filled. The money controllers are recreated when the currency changes, because
/// the mask (symbol, separators and decimal places) belongs to the currency.
class ReleaseFormReadyState extends ReleaseFormState {
  final ReleaseTypeEnum type;

  /// Local day of the release (without time).
  final DateTime date;

  /// Active accounts (fathers and children in a single list).
  final List<AccountEntity> accounts;

  /// Active credit cards.
  final List<CardEntity> cards;

  /// Categories of the budget month of [date].
  final List<CategoryEntity> categories;
  final List<PaymentMethodEntity> paymentMethods;

  /// Origin account (expense not paid with credit, revenue and transfer).
  final AccountEntity? account;

  /// Card charged by an expense paid with credit.
  final CardEntity? card;
  final AccountEntity? destination;
  final CategoryEntity? category;
  final PaymentMethodEntity? paymentMethod;
  final MoneyMaskedTextController amountController;

  /// Amount received by the destination of a transfer in another currency (informed by the user).
  final MoneyMaskedTextController destinationAmountController;

  /// Value added to a category in another currency: pre-filled by the quotation, editable (and
  /// required when there is no quotation).
  final MoneyMaskedTextController categoryAmountController;

  /// Quotations of the moment (`QuoteMobx`) plus the pairs fetched by the form.
  final QuoteSnapshot quotes;
  final bool isSaving;
  final bool isLoadingCategories;
  final bool isLoadingCategoryRate;

  /// The user typed the category amount: it is no longer replaced by the converted value until
  /// the category or the currency changes.
  final bool isCategoryAmountEdited;

  const ReleaseFormReadyState({
    required this.type,
    required this.date,
    required this.amountController,
    required this.destinationAmountController,
    required this.categoryAmountController,
    this.quotes = const QuoteSnapshot.empty(),
    this.accounts = const [],
    this.cards = const [],
    this.categories = const [],
    this.paymentMethods = const [],
    this.account,
    this.card,
    this.destination,
    this.category,
    this.paymentMethod,
    this.isSaving = false,
    this.isLoadingCategories = false,
    this.isLoadingCategoryRate = false,
    this.isCategoryAmountEdited = false,
  });

  /// An expense paid with credit charges a card instead of an account.
  bool get isCredit => type.isExpense && ( paymentMethod?.isCredit ?? false );

  /// Currency of the release: the one of the card (credit) or of the origin account.
  CoinEntity get coin {
    final card = this.card;
    if ( isCredit && card != null ) {
      return coinOfCard(card);
    }

    return coinOfAccount(account);
  }

  CoinEntity get destinationCoin => coinOfAccount(destination);

  /// A transfer between currencies needs the amount received (there is no quotation yet).
  bool get needsDestinationAmount => type.isTransfer && destination != null && destinationCoin.acronym != coin.acronym;

  /// Categories of the kind of the release, in any currency (another currency receives the
  /// converted value, see [needsCategoryAmount]).
  List<CategoryEntity> get categoryOptions {
    if ( type.isTransfer ) {
      return const [];
    }

    return categories.where((item) => item.isRevenue == type.isRevenue).toList();
  }

  /// Currency of the selected category (the user's one when the category has no currency).
  CoinEntity get categoryCoin {
    final category = this.category;
    return ( category == null ) ? coin : coinOfCategory(category);
  }

  /// The category is in another currency (compared by the ISO code): its value is informed apart.
  bool get needsCategoryAmount => !type.isTransfer && category != null && categoryCoin.acronym != coin.acronym;

  /// Quotation from the currency of the release to the one of the category, if any.
  ExchangeRateEntity? get categoryRate => needsCategoryAmount ? quotes.rate(coin.acronym, categoryCoin.acronym) : null;

  /// Any active account except the origin.
  List<AccountEntity> get destinationOptions {
    return accounts.where((item) => item.id != account?.id).toList();
  }

  ReleaseFormReadyState copyWith({
    ReleaseTypeEnum? type,
    DateTime? date,
    List<CategoryEntity>? categories,
    AccountEntity? Function()? account,
    CardEntity? Function()? card,
    AccountEntity? Function()? destination,
    CategoryEntity? Function()? category,
    PaymentMethodEntity? Function()? paymentMethod,
    MoneyMaskedTextController? amountController,
    MoneyMaskedTextController? destinationAmountController,
    MoneyMaskedTextController? categoryAmountController,
    QuoteSnapshot? quotes,
    bool? isSaving,
    bool? isLoadingCategories,
    bool? isLoadingCategoryRate,
    bool? isCategoryAmountEdited,
  }) {
    return ReleaseFormReadyState(
      type: type ?? this.type,
      date: date ?? this.date,
      accounts: accounts,
      cards: cards,
      categories: categories ?? this.categories,
      paymentMethods: paymentMethods,
      account: ( account == null ) ? this.account : account(),
      card: ( card == null ) ? this.card : card(),
      destination: ( destination == null ) ? this.destination : destination(),
      category: ( category == null ) ? this.category : category(),
      paymentMethod: ( paymentMethod == null ) ? this.paymentMethod : paymentMethod(),
      amountController: amountController ?? this.amountController,
      destinationAmountController: destinationAmountController ?? this.destinationAmountController,
      categoryAmountController: categoryAmountController ?? this.categoryAmountController,
      quotes: quotes ?? this.quotes,
      isSaving: isSaving ?? this.isSaving,
      isLoadingCategories: isLoadingCategories ?? this.isLoadingCategories,
      isLoadingCategoryRate: isLoadingCategoryRate ?? this.isLoadingCategoryRate,
      isCategoryAmountEdited: isCategoryAmountEdited ?? this.isCategoryAmountEdited,
    );
  }

  /// The currency is identified by the ISO code; an account without currency uses the user's one.
  static CoinEntity coinOfAccount( AccountEntity? account ) {
    final acronym = account?.coinAcronym ?? "";
    if ( account == null || acronym.trim().isEmpty ) {
      return _userCoin();
    }

    return CoinEntity(
      name: "coins.$acronym",
      acronym: acronym,
      symbol: account.coinSymbol ?? "",
      thousandSeparator: account.thousandSeparator ?? "",
      decimalSeparator: account.decimalSeparator ?? "",
      decimalPlaces: account.decimalPlaces,
    );
  }

  static CoinEntity coinOfCard( CardEntity card ) {
    return CoinEntity(
      name: "coins.${card.coinAcronym}",
      acronym: card.coinAcronym,
      symbol: card.coinSymbol,
      thousandSeparator: card.thousandSeparator,
      decimalSeparator: card.decimalSeparator,
      decimalPlaces: card.decimalPlaces,
    );
  }

  static CoinEntity _userCoin() {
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

  /// Categories without their own currency are in the user's currency.
  static CoinEntity coinOfCategory( CategoryEntity category ) {
    final acronym = ( category.coinAcronym ?? "" ).trim();
    if ( !category.hasOwnCoin ) {
      return _userCoin();
    }

    return CoinEntity(
      name: "coins.$acronym",
      acronym: acronym,
      symbol: category.coinSymbol,
      thousandSeparator: category.thousandSeparator,
      decimalSeparator: category.decimalSeparator,
      decimalPlaces: category.decimalPlaces,
    );
  }

  @override
  List<Object?> get props => [
    type,
    date,
    accounts,
    cards,
    categories,
    paymentMethods,
    account,
    card,
    destination,
    category,
    paymentMethod,
    amountController,
    destinationAmountController,
    categoryAmountController,
    quotes,
    isSaving,
    isLoadingCategories,
    isLoadingCategoryRate,
    isCategoryAmountEdited,
  ];
}

/// Release saved: the page refreshes the global stores and closes.
class ReleaseFormSuccessState extends ReleaseFormState {
  final String message;
  const ReleaseFormSuccessState( this.message );

  @override
  List<Object?> get props => [message];
}

/// One-shot error shown by the page listener. The cubit emits the form state right after it.
class ReleaseFormErrorState extends ReleaseFormState {
  final String message;
  final int id;
  const ReleaseFormErrorState({ required this.message, required this.id });

  @override
  List<Object?> get props => [message, id];
}
