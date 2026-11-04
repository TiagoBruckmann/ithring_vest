import 'package:flutter/material.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'card_mobx.g.dart';

@lazySingleton
class CardMobx extends _CardMobx with _$CardMobx {}

abstract class _CardMobx with Store {

  final _userUseCase = UserUseCase(getIt());
  final _cardUseCase = CardUseCase(getIt());

  final _accountMobx = getIt<AccountMobx>();

  @observable
  bool isLoading = false;

  ObservableList<CardEntity> cardsList = ObservableList();

  @action
  Future<void> getCards() async {

    if ( cardsList.isNotEmpty ) return;

    final response = await _cardUseCase.getCards();

    response.fold(
      ( failure ) => showError(failure.message),
      ( cards ) => cardsList.addAll(cards),
    );
  }

  @action
  void _setIsLoading( bool value ) => isLoading = value;

  /// ***********************
  /// CRIAÇÃO DO CARTÃO
  /// ***********************

  @observable
  TextEditingController nameController = TextEditingController();

  @observable
  MoneyMaskedTextController limitController = Session.fieldsFormatter.moneyController(0);

  @observable
  CardEntity card = CardEntity.empty();

  @observable
  AccountEntity selectedAccount = const AccountEntity.empty();

  @observable
  int closedDate = 3;

  @observable
  int dueDate = 10;

  @observable
  bool isUpdating = false;

  @observable
  bool isCardActive = true;

  final List<AccountEntity> accountList = [];
  final defaultClosedDate = 3;
  final defaultDueDate = 10;

  @action
  Future<void> setCardData({ CardEntity? value }) async {

    if ( Session.user.id.trim().isNotEmpty ) {
      await _accountMobx.getAccounts();

      if ( _accountMobx.accountList.isNotEmpty ) {
        accountList.addAll(_accountMobx.accountList);
        final defaultAccountIndex = _accountMobx.accountList.indexWhere((account) => account.isDefault);
        selectedAccount = _accountMobx.accountList[defaultAccountIndex];
      }

    }

    if ( value == null ) return;

    card = value;
    final accountIndex = _accountMobx.accountList.indexWhere((account) => account.id == card.accountId);

    nameController.text = card.name;
    limitController.updateValue(Session.coinFormatter.maskToDouble(card.valueLimit));
    selectedAccount = _accountMobx.accountList[accountIndex];
    closedDate = card.closedDate;
    dueDate = card.dueDate;
    setIsActiveCard(value: value.isActive);
    isUpdating = true;

  }

  @action
  Future<void> skipCreditCard() async {
    _setIsLoading(true);

    final response = await _userUseCase.updateUser(Session.user);
    _setIsLoading(false);

    response.fold(
      (failure) => _goToDashboard(),
      (success) => _goToDashboard(),
    );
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

  @action
  void selectAccount( AccountEntity value ) => selectedAccount = value;

  @action
  Future<void> validateAndRegisterCard( bool isRegister ) async {
    if ( !Session.formKey.currentState!.validate() ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    if ( closedDate > dueDate ) {
      return showError("toast.error.invalid_dates");
    }

    _setIsLoading(true);

    String id = "";
    String instalmentAmount = "0";
    String valueSpent = "0";
    if ( isUpdating ) {
      id = card.id;
      instalmentAmount = card.instatementAmount;
      valueSpent = card.valueSpent;
    }

    card = CardEntity(
      id: id,
      name: nameController.text,
      accountId: selectedAccount.id,
      instatementAmount: instalmentAmount,
      valueLimit: limitController.text,
      valueSpent: valueSpent,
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

    if ( isUpdating ) {
      return _updCard(isRegister);
    }

    final response = await _cardUseCase.createCard(card);
    _setIsLoading(false);

    response.fold(
      (failure) {

        showError(failure.message);

        if ( isRegister ) {
          return _goToDashboard();
        }
      },
      (cardResponse) {

        cardsList.add(cardResponse);
        clearCreateCardFields();

        if ( isRegister ) {
          return _goToDashboard();
        }

        return Session.navigation.pop();
      },
    );

  }

  @action
  Future<void> _updCard( bool isRegister ) async {
    final response = await _cardUseCase.updateCard(card);
    _setIsLoading(false);

    response.fold(
      (failure) => showError(failure.message),
      (success) {
        final cardIndex = cardsList.indexWhere((item) => item.id == card.id);
        cardsList[cardIndex] = card;
        clearCreateCardFields();
        return Session.navigation.pop();
      },
    );
  }

  @action
  void clearCreateCardFields() {
    nameController.clear();
    limitController.updateValue(0);
    card = CardEntity.empty();
    selectedAccount = const AccountEntity.empty();
    closedDate = defaultClosedDate;
    dueDate = defaultDueDate;
    isUpdating = false;
    setIsActiveCard(value: true);

  }

  @action
  void _goToDashboard() => Session.navigation.go(DashPath().dashboard);

}
