import 'package:ithring_vest/core/domain/entities/user_entity.dart';

/// BRL user with the default 50/30/20 balance and 6 months of emergency reserve.
UserEntity buildUser({ String stepMissing = "", bool isRegisterFinished = true, String id = "uid" }) {
  return UserEntity(
    id: id,
    photoUrl: "",
    name: "Murtagh",
    email: "murtagh@example.com",
    coinAcronym: "BRL",
    coinSymbol: "R\$",
    thousandSeparator: ".",
    decimalSeparator: ",",
    decimalPlaces: 2,
    createdAt: DateTime.utc(2024, 5, 10),
    stepMissing: stepMissing,
    financialBalance: UserFinancialBalanceEntity.default503020(),
    settings: UserSettingsEntity.defaultSettings(),
    oldBalance: 0,
    isRegisterFinished: isRegisterFinished,
  );
}
