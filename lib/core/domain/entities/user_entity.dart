import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';

class UserEntity extends Equatable {

  final String id, photoUrl, name, email, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, stepMissing;
  final UserFinancialBalanceEntity financialBalance;
  final UserSettingsEntity settings;
  final num oldBalance;
  final bool isRegisterFinished;
  final int decimalPlaces;
  final DateTime createdAt;

  const UserEntity({
    required this.id,
    required this.photoUrl,
    required this.name,
    required this.email,
    required this.coinAcronym,
    required this.coinSymbol,
    required this.thousandSeparator,
    required this.decimalSeparator,
    required this.stepMissing,
    required this.financialBalance,
    required this.settings,
    required this.oldBalance,
    required this.isRegisterFinished,
    required this.decimalPlaces,
    required this.createdAt,
  });

  factory UserEntity.empty() {
    return UserEntity(
      id: "",
      photoUrl: "",
      name: "",
      email: "",
      coinAcronym: "",
      coinSymbol: "",
      thousandSeparator: "",
      decimalSeparator: "",
      decimalPlaces: 2,
      createdAt: DateTime.utc(1970),
      stepMissing: "",
      financialBalance: UserFinancialBalanceEntity.default503020(),
      settings: UserSettingsEntity.defaultSettings(),
      oldBalance: 0,
      isRegisterFinished: false,
    );
  }

  factory UserEntity.register( String name, String email, CoinEntity coin ) {
    return UserEntity(
      id: "",
      photoUrl: "",
      name: name,
      email: email,
      coinAcronym: coin.acronym,
      coinSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
      createdAt: DateTime.now().toUtc(),
      stepMissing: StepMissingEnum.categories.name,
      financialBalance: UserFinancialBalanceEntity.default503020(),
      settings: UserSettingsEntity.defaultSettings(),
      oldBalance: 0,
      isRegisterFinished: false,
    );
  }

  UserEntity copyWith({
    UserFinancialBalanceEntity? financialBalance,
    String? stepMissing,
    bool? isRegisterFinished,
    CoinEntity? coin,
  }) {
    return UserEntity(
      id: id,
      photoUrl: photoUrl,
      name: name,
      email: email,
      coinAcronym: coin?.acronym ?? coinAcronym,
      coinSymbol: coin?.symbol ?? coinSymbol,
      thousandSeparator: coin?.thousandSeparator ?? thousandSeparator,
      decimalSeparator: coin?.decimalSeparator ?? decimalSeparator,
      decimalPlaces: coin?.decimalPlaces ?? decimalPlaces,
      createdAt: createdAt,
      stepMissing: stepMissing ?? this.stepMissing,
      financialBalance: financialBalance ?? this.financialBalance,
      settings: settings,
      oldBalance: oldBalance,
      isRegisterFinished: isRegisterFinished ?? this.isRegisterFinished,
    );
  }

  Map<String, dynamic> registerUserToJson( String userId ) {
    final Map<String, dynamic> map = {
      "id": userId,
      "name": name,
      "photo_url": photoUrl,
      "email": email,
      "coin_acronym" : coinAcronym,
      "coin_symbol" : coinSymbol,
      "thousand_separator" : thousandSeparator,
      "decimal_separator" : decimalSeparator,
      "decimal_places" : decimalPlaces,
      "step_missing" : stepMissing,
      "financial_balance": financialBalance.register503020(),
      "settings": settings.registerDefault(),
      "old_balance": oldBalance,
      "is_register_finished": isRegisterFinished,
      "created_at": createdAt.toUtc().toIso8601String(),
      "updated_at": "",
    };

    return map;
  }

  Map<String, dynamic> updUserToJson() {
    final Map<String, dynamic> map = {
      "id": id,
      "photo_url" : photoUrl,
      "name" : name,
      "email" : email,
      "coin_acronym" : coinAcronym,
      "coin_symbol" : coinSymbol,
      "thousand_separator" : thousandSeparator,
      "decimal_separator" : decimalSeparator,
      "decimal_places" : decimalPlaces,
      "financial_balance": financialBalance.update(),
      "settings": settings.update(),
      "old_balance": oldBalance,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };

    return map;
  }

  /// Register step that comes after [stepMissing]. Empty means the register is finished.
  String get nextStepMissing {
    final current = stepMissing.trim();
    if ( current == StepMissingEnum.categories.name ) {
      return StepMissingEnum.categoriesSelected.name;
    }

    if ( current == StepMissingEnum.categoriesSelected.name ) {
      return StepMissingEnum.accounts.name;
    }

    if ( current == StepMissingEnum.accounts.name ) {
      return StepMissingEnum.creditCard.name;
    }

    return "";
  }

  /// Local copy of the user after the current register step is concluded.
  UserEntity advanceRegisterStep() {
    final nextStep = nextStepMissing;
    return copyWith(stepMissing: nextStep, isRegisterFinished: nextStep.isEmpty);
  }

  Map<String, dynamic> updStatusRegisterJson() {
    final nextStep = nextStepMissing;
    return {
      "step_missing": nextStep,
      "is_register_finished": nextStep.isEmpty,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Replaces the financial strategy (the percentages of the revenue of each group).
  Map<String, dynamic> updFinancialBalanceJson( UserFinancialBalanceEntity balance ) {
    return {
      "financial_balance": balance.update(),
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Replaces the main currency. Accounts, cards and categories keep their own currency; the
  /// patrimony, the analysis and the financial health are converted to this one by the quotation.
  Map<String, dynamic> updCoinJson( CoinEntity coin ) {
    return {
      "coin_acronym": coin.acronym,
      "coin_symbol": coin.symbol,
      "thousand_separator": coin.thousandSeparator,
      "decimal_separator": coin.decimalSeparator,
      "decimal_places": coin.decimalPlaces,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Anonymizes the user document when the account is deleted: the data kept under the uid can no
  /// longer be linked to a person once the Firebase Auth user is removed.
  static Map<String, dynamic> deleteAccountJson() {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      "name": "",
      "email": "",
      "photo_url": "",
      "is_deleted": true,
      "deleted_at": now,
      "updated_at": now,
    };
  }

  /// Finishes the register regardless of the current step (e.g. skipping the credit card).
  Map<String, dynamic> finishRegisterJson() {
    return {
      "step_missing": "",
      "is_register_finished": true,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  @override
  String toString() => "UserEntity($id, $coinAcronym)";

  @override
  List<Object?> get props => [id, name, photoUrl, email, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, financialBalance, settings, oldBalance, isRegisterFinished, stepMissing, decimalPlaces, createdAt];

}

class UserFinancialBalanceEntity extends Equatable {
  final num essentialExpenses, nonEssentialExpenses, investments;

  const UserFinancialBalanceEntity( this.essentialExpenses, this.nonEssentialExpenses, this.investments );

   factory UserFinancialBalanceEntity.default503020() => const UserFinancialBalanceEntity(50, 30, 20);

  /// Each group is a percentage of the revenue, from [minPercentage] to [maxPercentage], changed in
  /// steps of [step] points; the three groups must add up to [total].
  static const int minPercentage = 0;
  static const int maxPercentage = 100;
  static const int step = 5;
  static const int total = 100;

  num get sum => essentialExpenses + nonEssentialExpenses + investments;

  bool get isComplete => sum == total;

  bool get isValid => isComplete && [essentialExpenses, nonEssentialExpenses, investments].every(_isInRange);

  /// The recommended model (50/30/20), compared by value (the model read from Firestore is another class).
  bool get isRecommended => essentialExpenses == 50 && nonEssentialExpenses == 30 && investments == 20;

  UserFinancialBalanceEntity copyWith({ num? essentialExpenses, num? nonEssentialExpenses, num? investments }) {
    return UserFinancialBalanceEntity(
      essentialExpenses ?? this.essentialExpenses,
      nonEssentialExpenses ?? this.nonEssentialExpenses,
      investments ?? this.investments,
    );
  }

  static bool _isInRange( num value ) => value >= minPercentage && value <= maxPercentage;

   Map<String, dynamic> register503020() {
    final Map<String, dynamic> map = {
      "essential_expenses": 50,
      "non_essential_expenses" : 30,
      "investments" : 20,
    };

    return map;
  }

   Map<String, dynamic> update() {
    final Map<String, dynamic> map = {
      "essential_expenses": essentialExpenses,
      "non_essential_expenses" : nonEssentialExpenses,
      "investments" : investments,
    };

    return map;
  }

  @override
  String toString() => "UserFinancialBalanceEntity(essentialExpenses: $essentialExpenses, nonEssentialExpenses: $nonEssentialExpenses, investments: $investments)";

  @override
  List<Object?> get props => [essentialExpenses, nonEssentialExpenses, investments];

}

class UserSettingsEntity extends Equatable {
  final int qtdMonthsEmergencyReserve;

  const UserSettingsEntity( this.qtdMonthsEmergencyReserve );

   factory UserSettingsEntity.defaultSettings() => const UserSettingsEntity(6);

   Map<String, dynamic> registerDefault() {
    final Map<String, dynamic> map = {
      "qtd_months_emergency_reserve": 6,
    };

    return map;
  }

   Map<String, dynamic> update() {
    final Map<String, dynamic> map = {
      "qtd_months_emergency_reserve": qtdMonthsEmergencyReserve,
    };

    return map;
  }

  @override
  String toString() => "UserSettingsEntity(qtdMonthsEmergencyReserve: $qtdMonthsEmergencyReserve)";

  @override
  List<Object?> get props => [qtdMonthsEmergencyReserve];

}
