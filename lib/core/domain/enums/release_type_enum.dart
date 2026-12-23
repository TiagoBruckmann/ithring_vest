/// Kind of a release. The payment of a card invoice is registered outside the app (on the due date),
/// so it is only shown.
enum ReleaseTypeEnum {
  expense,
  revenue,
  transfer,
  investment,
  cardPayment;

  /// Kinds registered by the user (the tabs of the release page).
  static const List<ReleaseTypeEnum> formTypes = [expense, revenue, transfer, investment];

  /// Value persisted in the release document, also used by the i18n keys.
  String get key => isCardPayment ? "card_payment" : name;

  bool get isExpense => this == ReleaseTypeEnum.expense;

  bool get isRevenue => this == ReleaseTypeEnum.revenue;

  bool get isTransfer => this == ReleaseTypeEnum.transfer;

  bool get isInvestment => this == ReleaseTypeEnum.investment;

  bool get isCardPayment => this == ReleaseTypeEnum.cardPayment;

  /// Kinds that can be changed or deleted after registered.
  bool get isEditable => isExpense || isRevenue || isTransfer;

  /// Expense and revenue are added to a monthly category; transfers and investments are not.
  bool get hasCategory => isExpense || isRevenue;

  /// Type persisted in the release document; an unknown value is a corrupted document.
  static ReleaseTypeEnum fromName( String name ) {
    return ReleaseTypeEnum.values.firstWhere(
      (type) => type.key == name,
      orElse: () => throw FormatException("Unknown release type: $name"),
    );
  }
}
