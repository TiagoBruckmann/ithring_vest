import 'package:flutter/cupertino.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'account_mobx.g.dart';

@lazySingleton
class AccountMobx extends _AccountMobx with _$AccountMobx {}

abstract class _AccountMobx with Store {

  final _typeAccountUseCase = TypeAccountUseCase(getIt());
  final _accountUseCase = AccountUseCase(getIt());
  final _coinUseCase = CoinUseCase(getIt());

  ObservableList<AccountEntity> accountList = ObservableList();

  @observable
  double totalPatrimonyAmount = 0;

  @observable
  String defaultAccountAmount = Session.coinFormatter.doubleToCoin(0);

  @observable
  AccountEntity? emergencyReserveAccount;

  @observable
  bool isLoading = false;

  @action
  void _setIsLoading( bool value ) => isLoading = value;

  @action
  Future<void> getAccounts() async {
    final response = await _accountUseCase.getUserAccounts();

    response.fold(
      ( failure ) => showError(failure.message),
      ( accounts ) async {
        final categoryMobx = getIt<CategoryMobx>();
        await categoryMobx.getCategories();

        accountList.addAll(accounts);
        final emergencyReserve = accountList.firstWhere((account) => account.name.contains("emergency_reserve"), orElse: AccountEntity.empty);

        if ( emergencyReserve.id.trim().isNotEmpty ) {
          emergencyReserveAccount = emergencyReserve;
        }

        for (  final account in accountList ) {
          totalPatrimonyAmount += Session.coinFormatter.maskToInt(account.amount);

          if ( account.isDefault ) {
            defaultAccountAmount = account.amount;
          }
        }

      },
    );
  }

  @action
  Future<void> deleteAccount( AccountEntity? account ) async {

    if ( account == null ) return;

    _setIsLoading(true);
    final response = await _accountUseCase.deleteUserAccount(account.id);
    _setIsLoading(false);

    response.fold(
      (failure) => showError(failure.message),
      (success) {
        showSuccess("toast.success.account_deleted");
        accountList.removeWhere((item) => item.id == account.id);
        clearCreateCardFields();
      },
    );
  }

  /// ***********************
  /// REGISTRO DA CONTA
  /// ***********************

  @observable
  TextEditingController nameController = TextEditingController();

  @observable
  MoneyMaskedTextController amountController = Session.fieldsFormatter.moneyController(0);

  ObservableList<TypeAccountEntity> typeAccountList = ObservableList();

  @observable
  CoinEntity defaultCoin = CoinEntity.defaultBrl();

  ObservableList<CoinEntity> coins = ObservableList();

  @observable
  AccountEntity account = AccountEntity.empty();

  @observable
  bool isUpdating = false;

  @action
  void setAccountData( AccountEntity? value ) {
    _getCoins();
    _getTypeAccounts();

    if ( value == null ) return;

    final coin = coins.firstWhere((coin) => coin.symbol == value.coinSymbol);

    account = value;

    nameController.text = account.name;
    amountController.updateValue(Session.coinFormatter.maskToDouble(account.amount));
    setDefaultCoin(coin);
    isUpdating = true;
  }

  @action
  void toggleTypeAccountSelection( TypeAccountEntity typeAccount ) {
    typeAccount = typeAccount.copyWith(isSelected: !typeAccount.isSelected);

    final list = List<TypeAccountEntity>.from(typeAccountList);
    final oldIndexSelectedItem = list.indexWhere((item) => item.isSelected);
    if ( !oldIndexSelectedItem.isNegative ) {
      final oldItem = list[oldIndexSelectedItem];
      list[oldIndexSelectedItem] = oldItem.copyWith(isSelected: !oldItem.isSelected);
    }

    final typeAccountIndex = list.indexWhere((element) => element.id == typeAccount.id);
    if ( !typeAccountIndex.isNegative ) {
      list[typeAccountIndex] = typeAccount;
    }

    typeAccountList.clear();
    typeAccountList.addAll(list);
  }

  @action
  void setDefaultCoin( CoinEntity coin ) {
    defaultCoin = coin;
    amountController = Session.fieldsFormatter.moneyController(
      amountController.numberValue,
      leftSymbol: defaultCoin.symbol,
      thousandSeparator: defaultCoin.thousandSeparator,
      decimalSeparator: defaultCoin.decimalSeparator,
    );
  }

  @action
  Future<void> validateAndRegisterAccount( bool isRegister ) async {
    if ( !Session.formKey.currentState!.validate() ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    final list = List<TypeAccountEntity>.of(typeAccountList);
    list.retainWhere((item) => item.isSelected);

    if ( list.isEmpty ) {
      return showError("validations.required.type_account");
    }

    _setIsLoading(true);

    final account = AccountEntity.createAccount(
      nameController.text,
      amountController.text,
      defaultCoin,
      list.first,
      isDefaultAccount: isRegister,
    );

    final response = await _accountUseCase.createUserAccount(account);
    _setIsLoading(false);

    response.fold(
      (failure) => showError(failure.message),
      (account) {

        String suffixMessage = "account_created";
        if ( isRegister ) {
          suffixMessage = "account_created_register_user";
        }

        showSuccess("toast.success.$suffixMessage");
        accountList.add(account);
        clearCreateCardFields();
        Session.navigation.pop();
      },
    );
  }

  @action
  void clearCreateCardFields() {
    nameController.clear();
    amountController.updateValue(0);
    setDefaultCoin(CoinEntity.defaultBrl());
    account = AccountEntity.empty();
    isUpdating = false;
  }

  @action
  Future<void> _getCoins() async {
    if (coins.length > 1) return;
    coins.clear();

    final response = await _coinUseCase.getCoins();
    response.fold(
      (failure) {
        showError(failure.message);
        coins.add(CoinEntity.defaultBrl());
      },
      (coinsList) {
        coins.addAll(coinsList);
      },
    );
  }

  @action
  Future<void> _getTypeAccounts() async {
    if (typeAccountList.length > 1) return;
    typeAccountList.clear();

    final response = await _typeAccountUseCase.getDefaultTypeAccount();
    response.fold(
      (failure) => showError(failure.message),
      (typeAccounts) => typeAccountList.addAll(typeAccounts),
    );
  }

}
