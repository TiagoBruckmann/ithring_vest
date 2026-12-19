/// The five pillars of the financial health evaluation (docs/financial-health-engine.md §4).
/// Their weights live in the versioned matrix (`FinancialHealthMatrix`).
enum FinancialHealthPillarEnum {
  security("security"),
  control("control"),
  credit("credit"),
  wealth("wealth"),
  planning("planning");

  /// Value persisted in the history and used as i18n key suffix.
  final String key;

  const FinancialHealthPillarEnum( this.key );

  static FinancialHealthPillarEnum fromKey( String key ) {
    return FinancialHealthPillarEnum.values.firstWhere(
      (pillar) => pillar.key == key,
      orElse: () => throw FormatException("Unknown financial health pillar: $key"),
    );
  }
}
