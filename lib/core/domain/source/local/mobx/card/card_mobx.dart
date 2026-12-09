import 'package:flutter/widgets.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'card_mobx.g.dart';

@lazySingleton
class CardMobx extends _CardMobx with _$CardMobx {
  CardMobx( super.cardUseCase, super.accountMobx );
}

abstract class _CardMobx with Store {

  final CardUseCase _cardUseCase;
  final AccountMobx _accountMobx;

  _CardMobx( this._cardUseCase, this._accountMobx );

  static const int defaultClosedDate = 3;
  static const int defaultDueDate = 10;

  @observable
  bool isLoading = false;

  @observable
  bool isLoaded = false;

  /// Result of the form actions (create, update, delete).
  @observable
  StoreResult? result;

  /// Failure while loading the list, shown by the pages that display it.
  @observable
  StoreResult? loadResult;

  ObservableList<CardEntity> cardsList = ObservableList();

  @action
  Future<void> getCards({ bool forceRefresh = false }) async {
    final pending = _cardsRequest;
    if ( pending != null && !forceRefresh ) {
      return pending;
    }

    if ( isLoaded && !forceRefresh ) {
      return;
    }

    final request = _fetchCards();
    _cardsRequest = request;
    try {
      await request;
    } finally {
      if ( identical(_cardsRequest, request) ) {
        _cardsRequest = null;
      }
    }
  }

  /// Load in progress, awaited by the callers that arrive before it ends (e.g. the release form
  /// opened while the cards are refreshed after a release), so they never read old expenses.
  Future<void>? _cardsRequest;

  @action
  Future<void> _fetchCards() async {
    final response = await _cardUseCase.getCards();
    _applyCards(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( cards ) => cards,
    ));
  }

  @action
  void _applyCards( List<CardEntity>? cards ) {
    if ( cards == null ) {
      return;
    }

    cardsList
      ..clear()
      ..addAll(cards);
    isLoaded = true;
  }

  @action
  void _setIsLoading( bool value ) => isLoading = value;

  @action
  Future<void> deleteCard( CardEntity? card ) async {
    if ( card == null ) {
      return;
    }

    _setIsLoading(true);
    final response = await _cardUseCase.deleteCard(card);

    await response.fold(
      ( failure ) async {
        result = StoreFailure(failure.message);
      },
      ( _ ) async {
        clearFields();
        await getCards(forceRefresh: true);
        result = const StoreSuccess("toast.success.card_deleted");
      },
    );
    _setIsLoading(false);
  }

  /// ***********************
  /// CRIAÇÃO DO CARTÃO
  /// ***********************

  @observable
  TextEditingController nameController = TextEditingController();

  @observable
  MoneyMaskedTextController limitController = Session.fieldsFormatter.moneyController(0);

  @observable
  CardEntity card = const CardEntity.empty();

  @observable
  AccountEntity selectedAccount = const AccountEntity.empty();

  @observable
  int closedDate = defaultClosedDate;

  @observable
  int dueDate = defaultDueDate;

  @observable
  bool isUpdating = false;

  @observable
  bool isCardActive = true;

  /// Only root accounts (fathers and independent ones) can be linked to a new card:
  /// the card belongs to the father account, never to its children.
  @computed
  List<AccountEntity> get accountList => _accountMobx.accountList.toList();

  @action
  Future<void> setCardData({ CardEntity? value }) async {
    if ( Session.user.id.trim().isNotEmpty ) {
      await _accountMobx.getAccounts();
    }

    // A card being updated keeps its linked account, even if it is a child account.
    final accounts = ( value == null ) ? accountList : _accountMobx.allAccounts;
    final accountId = value?.accountId ?? _accountMobx.defaultAccount?.id ?? "";
    final index = accounts.indexWhere((account) => account.id == accountId);

    if ( !index.isNegative ) {
      selectAccount(accounts[index]);
    } else if ( value != null ) {
      // The card may be linked to an inactive account: never link it silently to another one.
      await _selectInactiveAccount(accountId);
    } else if ( accounts.isNotEmpty ) {
      selectAccount(accounts.first);
    }

    if ( value == null ) {
      return;
    }

    card = value;
    nameController.text = value.name;
    limitController.updateValue(Session.coinFormatter.intToDouble(value.valueLimitInCents));
    closedDate = value.closedDate;
    dueDate = value.dueDate;
    setIsActiveCard(value: value.isActive);
    isUpdating = true;
  }

  Future<void> _selectInactiveAccount( String accountId ) async {
    await _accountMobx.getInactiveAccounts();

    final inactiveAccounts = _accountMobx.allInactiveAccounts;
    final index = inactiveAccounts.indexWhere((account) => account.id == accountId);
    if ( !index.isNegative ) {
      selectAccount(inactiveAccounts[index]);
    }
  }

  @action
  List<int> getDaysList() {
    return List.generate(28, (index) => index + 1);
  }

  @action
  void setIsActiveCard({ bool? value }) => isCardActive = value ?? !isCardActive;

  @action
  void selectClosedDate( int day ) => closedDate = day;

  @action
  void selectDueDate( int day ) => dueDate = day;

  /// The limit follows the currency of the linked account.
  @action
  void selectAccount( AccountEntity value ) {
    selectedAccount = value;
    limitController = Session.fieldsFormatter.moneyController(
      limitController.numberValue,
      leftSymbol: value.coinSymbol,
      thousandSeparator: value.thousandSeparator,
      decimalSeparator: value.decimalSeparator,
      precision: value.decimalPlaces,
    );
  }

  /// The form must be validated by the UI before calling this method.
  @action
  Future<void> validateAndRegisterCard( bool isRegister ) async {
    if ( selectedAccount.id.trim().isEmpty ) {
      result = const StoreFailure("validations.required.linked_account");
      return;
    }

    final newCard = CardEntity(
      id: isUpdating ? card.id : "",
      name: nameController.text.trim(),
      accountId: selectedAccount.id,
      instatementAmount: isUpdating ? card.instatementAmount : "0",
      valueLimit: limitController.text,
      valueSpent: isUpdating ? card.valueSpent : "0",
      percentage: "0",
      coinAcronym: selectedAccount.coinAcronym ?? Session.user.coinAcronym,
      coinSymbol: selectedAccount.coinSymbol ?? Session.user.coinSymbol,
      thousandSeparator: selectedAccount.thousandSeparator ?? Session.user.thousandSeparator,
      decimalSeparator: selectedAccount.decimalSeparator ?? Session.user.decimalSeparator,
      decimalPlaces: selectedAccount.decimalPlaces,
      closedDate: closedDate,
      dueDate: dueDate,
      isActive: isCardActive,
    );

    if ( !_cardUseCase.isValidDates(newCard) ) {
      result = const StoreFailure("toast.error.invalid_dates");
      return;
    }

    _setIsLoading(true);

    final response = ( isUpdating )
        ? await _cardUseCase.updateCard(newCard, isAccountBlocked: selectedAccount.isBlocked)
        : ( await _cardUseCase.createCard(newCard, user: Session.user) ).map((_) {});

    await response.fold(
      ( failure ) async {
        result = StoreFailure(failure.message);
      },
      ( _ ) async {
        final message = isUpdating ? "toast.success.card_updated" : "toast.success.card_created";
        clearFields();
        await getCards(forceRefresh: true);
        result = StoreSuccess(message);
      },
    );
    _setIsLoading(false);
  }

  @action
  void clearFields() {
    nameController.clear();
    limitController.updateValue(0);
    card = const CardEntity.empty();
    selectedAccount = const AccountEntity.empty();
    closedDate = defaultClosedDate;
    dueDate = defaultDueDate;
    isUpdating = false;
    setIsActiveCard(value: true);
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    clearFields();
    cardsList.clear();
    isLoaded = false;
    _cardsRequest = null;
    isLoading = false;
    result = null;
    loadResult = null;
  }

}
