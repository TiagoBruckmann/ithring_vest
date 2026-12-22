import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/session.dart';

const brl = CoinEntity.defaultBrl();

const usd = CoinEntity(
  name: "coins.USD",
  acronym: "USD",
  symbol: "\$",
  thousandSeparator: ",",
  decimalSeparator: ".",
  decimalPlaces: 2,
);

const testEmail = "murtagh@example.com";

/// Satisfies `FieldsValidationUtils.validatePassword` (length, number, letters and special character).
const testPassword = "Senha@123";

/// BRL user with the default 50/30/20 balance.
UserEntity buildUser({ String stepMissing = "", bool isRegisterFinished = true, String id = "uid" }) {
  return UserEntity(
    id: id,
    photoUrl: "",
    name: "Murtagh Morzansson",
    email: testEmail,
    coinAcronym: brl.acronym,
    coinSymbol: brl.symbol,
    thousandSeparator: brl.thousandSeparator,
    decimalSeparator: brl.decimalSeparator,
    decimalPlaces: brl.decimalPlaces,
    createdAt: DateTime.utc(2024, 5, 10),
    stepMissing: stepMissing,
    financialBalance: UserFinancialBalanceEntity.default503020(),
    settings: UserSettingsEntity.defaultSettings(),
    oldBalance: 0,
    isRegisterFinished: isRegisterFinished,
  );
}

/// Masked value exactly as the app shows it, from minor units.
String formatCoin( int amount, { CoinEntity coin = brl } ) {
  return Session.coinFormatter.intToCoin(
    amount,
    leftSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
  );
}

/// Account whose balance is informed in minor units (cents).
AccountEntity buildAccount({
  required String id,
  required String name,
  int amount = 0,
  CoinEntity coin = brl,
  bool isDefault = false,
  String father = "",
  String typeAccount = "default_type_account.checking_account",
  bool isBlocked = false,
  bool isInvestmentAccount = false,
  double qtdStock = 0,
  bool hasQtdStock = false,
}) {
  return AccountEntity(
    id: id,
    name: name,
    typeAccount: typeAccount,
    father: father,
    amount: formatCoin(amount, coin: coin),
    oldBalance: formatCoin(0, coin: coin),
    isDefault: isDefault,
    isBlocked: isBlocked,
    isInvestmentAccount: isInvestmentAccount,
    qtdStock: qtdStock,
    hasRate: false,
    hasQtdStock: hasQtdStock,
    coinAcronym: coin.acronym,
    coinSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
  );
}

/// Same organization returned by `AccountUseCase.getUserAccounts` (father -> children).
List<AccountEntity> hierarchy( List<AccountEntity> accounts ) => const AccountAggregator().buildHierarchy(accounts);

CardEntity buildCard({ required String id, required String name, required String accountId, int limit = 300000, int spent = 0, bool isActive = true }) {
  return CardEntity(
    id: id,
    name: name,
    accountId: accountId,
    coinAcronym: brl.acronym,
    coinSymbol: brl.symbol,
    thousandSeparator: brl.thousandSeparator,
    decimalSeparator: brl.decimalSeparator,
    decimalPlaces: brl.decimalPlaces,
    instatementAmount: formatCoin(0),
    valueLimit: formatCoin(limit),
    valueSpent: formatCoin(spent),
    percentage: "0",
    closedDate: 3,
    dueDate: 10,
    isActive: isActive,
  );
}

const checkingType = TypeAccountEntity(id: "checking_account", name: "default_type_account.checking_account", decimalPlaces: 2);

const savingsType = TypeAccountEntity(id: "savings", name: "default_type_account.savings", decimalPlaces: 2);

const typeAccounts = [checkingType, savingsType];

/// Default categories (liquibase) shown in the register: names are plain text (no i18n key).
const salaryCategory = CategoryEntity("salary", "Salario", null, true, false, 0, 0, 0, 2);
const houseCategory = CategoryEntity("house", "Moradia", null, false, true, 0, 0, 0, 2);
const leisureCategory = CategoryEntity("leisure", "Lazer", null, false, false, 0, 0, 0, 2);

const defaultCategories = [salaryCategory, houseCategory, leisureCategory];

/// User copies of the selected categories, already in the user currency and with monthly limits.
List<CategoryEntity> userCategories({ int revenue = 500000, int essential = 200000, int spentEssential = 0 }) {
  return [
    CategoryEntity("salary", "Salario", null, true, false, revenue, revenue, 0, 2, coinSymbol: brl.symbol, thousandSeparator: brl.thousandSeparator, decimalSeparator: brl.decimalSeparator, coinAcronym: brl.acronym, isSelected: true),
    CategoryEntity("house", "Moradia", null, false, true, essential, spentEssential, 0, 2, coinSymbol: brl.symbol, thousandSeparator: brl.thousandSeparator, decimalSeparator: brl.decimalSeparator, coinAcronym: brl.acronym, isSelected: true),
  ];
}

/// Payment methods of the expenses (default collection `payment_methods`).
const pixMethod = PaymentMethodEntity(id: "pix", name: "payment_method.pix");
const creditMethod = PaymentMethodEntity(id: "credit", name: PaymentMethodEntity.creditName);
const paymentMethods = [pixMethod, creditMethod];
