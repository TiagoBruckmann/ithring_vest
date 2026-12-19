/// State of a financial health indicator (docs/financial-health-engine.md §5.3).
///
/// Only [calculated] indicators have a score; [insufficientData] and [error] are never turned
/// into zero, and [notApplicable] ones have their weight redistributed inside the pillar.
enum IndicatorStatusEnum {
  calculated("calculated"),
  insufficientData("insufficient_data"),
  notApplicable("not_applicable"),
  error("error");

  /// Value persisted in the history and used as i18n key suffix.
  final String key;

  const IndicatorStatusEnum( this.key );

  static IndicatorStatusEnum fromKey( String key ) {
    return IndicatorStatusEnum.values.firstWhere(
      (status) => status.key == key,
      orElse: () => throw FormatException("Unknown indicator status: $key"),
    );
  }
}
