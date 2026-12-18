/// Classification of the overall financial health score (docs/financial-health-engine.md §3).
enum FinancialHealthLevelEnum {
  bad,
  average,
  good,
  veryGood;

  /// i18n key suffix (`pages.financial_health.level.<key>`).
  String get key => switch ( this ) {
    FinancialHealthLevelEnum.bad => "bad",
    FinancialHealthLevelEnum.average => "average",
    FinancialHealthLevelEnum.good => "good",
    FinancialHealthLevelEnum.veryGood => "very_good",
  };

  /// Level persisted in the history with [key]; null for a record without score.
  static FinancialHealthLevelEnum? fromKey( String? key ) {
    if ( key == null ) {
      return null;
    }

    return FinancialHealthLevelEnum.values.firstWhere(
      (level) => level.key == key,
      orElse: () => throw FormatException("Unknown financial health level: $key"),
    );
  }

  /// Level of a rounded score: 0–49 bad, 50–69 average, 70–89 good, 90–100 very good.
  static FinancialHealthLevelEnum fromScore( int score ) {
    if ( score >= 90 ) {
      return FinancialHealthLevelEnum.veryGood;
    }

    if ( score >= 70 ) {
      return FinancialHealthLevelEnum.good;
    }

    if ( score >= 50 ) {
      return FinancialHealthLevelEnum.average;
    }

    return FinancialHealthLevelEnum.bad;
  }
}
