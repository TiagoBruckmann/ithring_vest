/// Kind of a release (the tabs of the release page).
enum ReleaseTypeEnum {
  expense,
  revenue,
  transfer,
  investment;

  bool get isExpense => this == ReleaseTypeEnum.expense;

  bool get isRevenue => this == ReleaseTypeEnum.revenue;

  bool get isTransfer => this == ReleaseTypeEnum.transfer;

  bool get isInvestment => this == ReleaseTypeEnum.investment;

  /// Expense and revenue are added to a monthly category; transfers and investments are not.
  bool get hasCategory => isExpense || isRevenue;

  /// Type persisted in the release document; an unknown value is a corrupted document.
  static ReleaseTypeEnum fromName( String name ) {
    return ReleaseTypeEnum.values.firstWhere(
      (type) => type.name == name,
      orElse: () => throw FormatException("Unknown release type: $name"),
    );
  }
}
