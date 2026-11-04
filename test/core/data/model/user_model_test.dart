import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';

void main() {
  Map<String, dynamic> userJson() => {
    "id": "",
    "photo_url": "",
    "name": "Murtagh",
    "email": "murtagh@example.com",
    "coin_acronym": "USD",
    "coin_symbol": "\$",
    "thousand_separator": ",",
    "decimal_separator": ".",
    "decimal_places": 2,
    "step_missing": "categories",
    "financial_balance": {"essential_expenses": 50, "non_essential_expenses": 30, "investments": 20},
    "settings": {"qtd_months_emergency_reserve": 6},
    "old_balance": 0,
    "is_register_finished": false,
  };

  group( 'UserModel.fromJson', () {
    test( 'should keep the user currency and financial settings', () {
      final model = UserModel.fromJson(userJson());

      expect(model.coinAcronym, "USD");
      expect(model.financialBalance.essentialExpenses, 50);
      expect(model.settings.qtdMonthsEmergencyReserve, 6);
    } );

    test( 'should fail on a document without the required currency fields', () {
      final json = userJson()..remove("decimal_places");

      expect(() => UserModel.fromJson(json), throwsA(isA<TypeError>()));
    } );

    test( 'should not send the user name to a third-party avatar service on register', () {
      final model = UserModel.fromJson(userJson()).setRegisterData("uid");

      expect(model.id, "uid");
      expect(model.photoUrl, isEmpty);
    } );
  } );
}
