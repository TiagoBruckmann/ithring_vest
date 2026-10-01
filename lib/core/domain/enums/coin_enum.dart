enum CoinEnum {
  dollar("USD", "\$", ",", "."),
  euro("EUR", "€", ".", ","),
  pound("GBP", "£", ".", ",");

  final String acronym;
  final String coinSymbol;
  final String thousandSeparator;
  final String decimalSeparator;

  const CoinEnum(this.acronym, this.coinSymbol, this.thousandSeparator, this.decimalSeparator);
}
