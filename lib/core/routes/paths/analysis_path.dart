class AnalysisPath {
  static final _instance = AnalysisPath._();

  AnalysisPath._();

  factory AnalysisPath() => _instance;

  final String analysis = "/analysis";
  final String financialStrategy = "/financial-strategy";
}
