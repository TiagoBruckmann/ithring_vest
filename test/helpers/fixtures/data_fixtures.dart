// Firestore documents as stored by the app. Money is always in minor units (value x 100).

Map<String, dynamic> accountJson( {
  String id = "account",
  bool isBlocked = false,
  int amount = 150050,
} ) {
  return {
    "id": id,
    "name": "name_$id",
    "father": "",
    "type_account": "default_type_account.checking_account",
    "is_default": false,
    "is_blocked": isBlocked,
    "is_investment_account": false,
    "amount": amount,
    "old_balance": 0,
    "qtd_stock": 0,
    "has_rate": false,
    "has_qtd_stock": false,
    "rate": 0,
    "coin_acronym": "BRL",
    "coin_symbol": "R\$",
    "thousand_separator": ".",
    "decimal_separator": ",",
    "decimal_places": 2,
  };
}

Map<String, dynamic> cardJson( { String id = "card", bool isActive = true } ) {
  return {
    "id": id,
    "account_id": "account",
    "name": "name_$id",
    "value_limit": 100000,
    "value_spent": 25000,
    "installment_amount": 0,
    "percentage": 2500,
    "is_active": isActive,
    "coin_acronym": "BRL",
    "coin_symbol": "R\$",
    "thousand_separator": ".",
    "decimal_separator": ",",
    "decimal_places": 2,
    "closed_date": 3,
    "due_date": 10,
  };
}

Map<String, dynamic> categoryJson( {
  String id = "category",
  bool isRevenue = false,
  bool isEssentialExpense = false,
} ) {
  return {
    "id": id,
    "name": "name_$id",
    "is_revenue": isRevenue,
    "is_essential_expense": isEssentialExpense,
    "value_limit": 50000,
    "value_spent": 10000,
    "percentage": 2000,
    "coin_acronym": "BRL",
    "coin_symbol": "R\$",
    "thousand_separator": ".",
    "decimal_separator": ",",
    "decimal_places": 2,
  };
}

Map<String, dynamic> coinJson( String acronym, { int decimalPlaces = 2 } ) {
  return {
    "acronym": acronym,
    "name": "coins.$acronym",
    "symbol": acronym,
    "thousand_separator": ".",
    "decimal_separator": ",",
    "decimal_places": decimalPlaces,
  };
}

Map<String, dynamic> typeAccountJson( { required String id, required bool showInUserRegister } ) {
  return {
    "id": id,
    "name": "name_$id",
    "decimal_places": 2,
    "show_in_user_register": showInUserRegister,
  };
}

Map<String, dynamic> userJson( { String id = "uid" } ) {
  return {
    "id": id,
    "photo_url": "",
    "name": "Murtagh",
    "email": "murtagh@example.com",
    "coin_acronym": "BRL",
    "coin_symbol": "R\$",
    "thousand_separator": ".",
    "decimal_separator": ",",
    "decimal_places": 2,
    "step_missing": "",
    "financial_balance": {
      "essential_expenses": 50,
      "non_essential_expenses": 30,
      "investments": 20,
    },
    "settings": {
      "qtd_months_emergency_reserve": 6,
    },
    "old_balance": 0,
    "is_register_finished": true,
    "created_at": "2024-05-10T12:00:00.000Z",
  };
}
