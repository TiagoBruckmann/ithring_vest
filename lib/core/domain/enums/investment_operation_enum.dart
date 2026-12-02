/// Operation of an investment release: a purchase (contribution) or a sale (redemption).
enum InvestmentOperationEnum {
  buy,
  sell;

  bool get isBuy => this == InvestmentOperationEnum.buy;

  bool get isSell => this == InvestmentOperationEnum.sell;

  /// Operation persisted in the release document; an unknown value is a corrupted document.
  static InvestmentOperationEnum fromName( String name ) {
    return InvestmentOperationEnum.values.firstWhere(
      (operation) => operation.name == name,
      orElse: () => throw FormatException("Unknown investment operation: $name"),
    );
  }
}
