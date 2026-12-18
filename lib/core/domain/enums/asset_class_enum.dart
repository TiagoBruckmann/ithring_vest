/// Asset classes counted by the diversification indicator, derived from the account type
/// (`type_account`, kept by the liquibase). Checking, savings, cash and emergency reserve
/// accounts are not investments and have no class.
enum AssetClassEnum {
  fixedIncome,
  stocks,
  realEstateFunds,
  etfs,
  bdrs,
  crypto,
  retirement,
  international;

  static const String _prefix = "default_type_account.";

  static const Map<String, AssetClassEnum> _byType = {
    "cdi": AssetClassEnum.fixedIncome,
    "lci_lca": AssetClassEnum.fixedIncome,
    "treasury_bonds": AssetClassEnum.fixedIncome,
    "stock": AssetClassEnum.stocks,
    "fii": AssetClassEnum.realEstateFunds,
    "etf": AssetClassEnum.etfs,
    "bdr": AssetClassEnum.bdrs,
    "bitcoin": AssetClassEnum.crypto,
    "ethereum": AssetClassEnum.crypto,
    "usdc": AssetClassEnum.crypto,
    "retirement": AssetClassEnum.retirement,
    "international": AssetClassEnum.international,
  };

  /// Class of an account type (`default_type_account.stock` or `stock`), or null when the type is
  /// not an investment class.
  static AssetClassEnum? fromTypeAccount( String typeAccount ) {
    final type = typeAccount.trim();
    final name = type.startsWith(_prefix) ? type.substring(_prefix.length) : type;
    return _byType[name];
  }
}
