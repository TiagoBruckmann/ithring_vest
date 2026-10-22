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
import 'package:ithring_vest/modules/auth/routes/auth_path.dart';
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
    if ( accountList.isNotEmpty ) return;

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

  @observable
  MoneyMaskedTextController qtdStockController = Session.fieldsFormatter.qtdStockController(0);

  ObservableList<TypeAccountEntity> typeAccountList = ObservableList();

  @observable
  CoinEntity defaultCoin = CoinEntity.defaultBrl();

  ObservableList<CoinEntity> coins = ObservableList();

  @observable
  AccountEntity account = AccountEntity.empty();

  @observable
  AccountEntity fatherAccount = AccountEntity.empty();

  @observable
  bool isBlocked = false;

  @observable
  bool isUpdating = false;

  @action
  Future<void> setAccountData({ AccountEntity? accountToUpd, bool isRegisterUser = false }) async {
    await Future.wait([
      _getCoins(),
      _getAllTypeAccounts(isRegisterUser),
    ]);

    if ( accountToUpd == null ) return;

    final coin = coins.firstWhere((coin) => coin.symbol == accountToUpd.coinSymbol);

    account = accountToUpd;

    setFatherAccount(accountToUpd.father);
    nameController.text = account.name;
    amountController.updateValue(Session.coinFormatter.maskToDouble(account.amount));
    qtdStockController.updateValue(account.qtdStock);
    setDefaultCoin(coin);
    isBlocked = account.isBlocked;
    isUpdating = true;
  }

  @action
  void setFatherAccount( String accountId, { AccountEntity? account }) {

    if ( account != null ) {
      fatherAccount = account;
      return;
    }

    final index = accountList.indexWhere((item) => item.id == accountId);
    if ( index != -1 ) {
      fatherAccount = accountList[index];
    }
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

    account = account.copyWith(isInvestmentAccount: typeAccount.isInvestmentAccount);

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

    if ( isUpdating ) {
      return _updateAccount();
    }

    final list = List<TypeAccountEntity>.of(typeAccountList);
    list.retainWhere((item) => item.isSelected);

    if ( list.isEmpty ) {
      return showError("validations.required.type_account");
    }

    return _createAccount(isRegister, list);
  }

  @action
  void clearCreateCardFields() {
    nameController.clear();
    amountController.updateValue(0);
    qtdStockController.updateValue(0);
    setDefaultCoin(CoinEntity.defaultBrl());
    account = AccountEntity.empty();
    fatherAccount = AccountEntity.empty();
    isUpdating = false;

    final list = List<TypeAccountEntity>.from(typeAccountList);
    final oldIndexSelectedItem = list.indexWhere((item) => item.isSelected);
    if ( !oldIndexSelectedItem.isNegative ) {
      final oldItem = list[oldIndexSelectedItem];
      list[oldIndexSelectedItem] = oldItem.copyWith(isSelected: !oldItem.isSelected);
    }

    typeAccountList.clear();
    typeAccountList.addAll(list);

  }

  @action
  Future<void> _getCoins() async {
    if ( coins.length > 1 ) return;
    coins.clear();

    final response = await _coinUseCase.getCoins();
    response.fold(
      (failure) {
        showError(failure.message);
        coins.add(CoinEntity.defaultBrl());
      },
      (coinsList) => coins.addAll(coinsList),
    );
  }

  @action
  Future<void> _getAllTypeAccounts( bool isRegisterUser ) async {

    if ( isRegisterUser ) {
      return _getUserRegisterTypeAccounts();
    }

    final response = await _typeAccountUseCase.getAllTypeAccounts();
    response.fold(
      (failure) => showError(failure.message),
      (typeAccounts) => typeAccountList.addAll(typeAccounts),
    );
  }
  @action
  Future<void> _getUserRegisterTypeAccounts() async {
    typeAccountList.clear();

    final response = await _typeAccountUseCase.getUserRegisterTypeAccounts();
    response.fold(
      (failure) => showError(failure.message),
      (typeAccounts) => typeAccountList.addAll(typeAccounts),
    );
  }

  @action
  Future<void> _createAccount( bool isRegister, List<TypeAccountEntity> typeAccounts ) async {
    _setIsLoading(true);

    final account = AccountEntity.createAccount(
      nameController.text,
      amountController.text,
      defaultCoin,
      typeAccounts.first,
      isDefaultAccount: isRegister,
      qtdStock: qtdStockController.numberValue,
      father: fatherAccount.id,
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

        if ( fatherAccount.id.trim().isNotEmpty ) {
          final index = accountList.indexWhere((item) => item.id == fatherAccount.id);
          if ( !index.isNegative ) {
            final father = accountList[index];

            if ( father.isInvestmentAccount ) {
              father.investmentChildren.add(account);
            } else {
              father.accountsChildren.add(account);
            }

            accountList[index] = father;
          }
        } else {
          accountList.add(account);
        }

        clearCreateCardFields();

        if ( !isRegister ) {
          return Session.navigation.pop();
        }

        Session.navigation.go(AuthPath.loginPath.presentation);
        Session.navigation.go(AuthPath.registerPath.register);

      },
    );
  }

  @action
  Future<void> _updateAccount() async {
    _setIsLoading(true);

    final updatedAccount = account.copyWith(
      amount: Session.coinFormatter.maskToInt(amountController.text),
      isBlocked: isBlocked,
      qtdStock: Session.coinFormatter.maskToDouble(qtdStockController.text),
    );

    final response = await _accountUseCase.updateUserAccount(updatedAccount);
    _setIsLoading(false);

    response.fold(
      (failure) => showError(failure.message),
      (success) {
        showSuccess("toast.success.account_updated");

        final index = accountList.indexWhere((item) => item.id == updatedAccount.id);
        if ( !index.isNegative ) {
          accountList[index] = updatedAccount;
        }

        clearCreateCardFields();
        Session.navigation.pop();
      },
    );

  }

}
