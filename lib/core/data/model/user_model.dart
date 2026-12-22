import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';

class UserModel extends UserEntity with Equatable {
  UserModel({required super.id, required super.photoUrl, required super.name, required super.email, required super.coinAcronym, required super.coinSymbol, required super.thousandSeparator, required super.decimalSeparator, required super.decimalPlaces, required super.createdAt, required super.stepMissing, required super.financialBalance, required super.settings, required super.oldBalance, required super.isRegisterFinished });

  factory UserModel.fromJson( Map<String, dynamic> json ) {
    return UserModel(
      id: json["id"] as String,
      photoUrl: json["photo_url"] as String,
      name: json["name"] as String,
      email: json["email"] as String,
      coinAcronym: json["coin_acronym"] as String,
      coinSymbol: json["coin_symbol"] as String,
      thousandSeparator: json["thousand_separator"] as String,
      decimalSeparator: json["decimal_separator"] as String,
      decimalPlaces: json["decimal_places"] as int,
      createdAt: DateTime.parse(json["created_at"] as String),
      stepMissing: json["step_missing"] as String,
      financialBalance: UserFinancialBalanceModel.fromJson(json["financial_balance"] as Map<String, dynamic>),
      settings: UserSettingsModel.fromJson(json["settings"] as Map<String, dynamic>),
      oldBalance: json["old_balance"] as num,
      isRegisterFinished: json["is_register_finished"] as bool,
    );
  }

  factory UserModel.fromEntity( UserEntity user ) {
    return UserModel(
      id: "",
      photoUrl: "",
      name: user.name,
      email: user.email,
      coinAcronym: user.coinAcronym,
      coinSymbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
      createdAt: user.createdAt,
      stepMissing: user.stepMissing,
      financialBalance: UserFinancialBalanceModel.fromEntity(user.financialBalance),
      settings: UserSettingsModel.fromEntity(user.settings),
      oldBalance: user.oldBalance,
      isRegisterFinished: user.isRegisterFinished,
    );
  }

  /// No third-party avatar service: the UI shows the user's initials.
  UserModel setRegisterData( String id ) {
    return UserModel(
      id: id,
      photoUrl: "",
      name: name,
      email: email,
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      createdAt: createdAt,
      stepMissing: stepMissing,
      financialBalance: financialBalance,
      settings: settings,
      oldBalance: oldBalance,
      isRegisterFinished: isRegisterFinished,
    );
  }

}

class UserFinancialBalanceModel extends UserFinancialBalanceEntity with Equatable {
  UserFinancialBalanceModel(super.essentialExpenses, super.nonEssentialExpenses, super.investments);

  factory UserFinancialBalanceModel.fromJson( Map<String, dynamic> json ) {
    return UserFinancialBalanceModel(
      json["essential_expenses"] as num,
      json["non_essential_expenses"] as num,
      json["investments"] as num,
    );
  }

  factory UserFinancialBalanceModel.fromEntity( UserFinancialBalanceEntity entity ) {
    return UserFinancialBalanceModel(
      entity.essentialExpenses,
      entity.nonEssentialExpenses,
      entity.investments,
    );
  }

}

class UserSettingsModel extends UserSettingsEntity with Equatable {
  UserSettingsModel( super.qtdMonthsEmergencyReserve );

  factory UserSettingsModel.fromJson( Map<String, dynamic> json ) {
    return UserSettingsModel(
      json["qtd_months_emergency_reserve"] as int,
    );
  }

  factory UserSettingsModel.fromEntity( UserSettingsEntity entity ) {
    return UserSettingsModel(
      entity.qtdMonthsEmergencyReserve,
    );
  }

}
