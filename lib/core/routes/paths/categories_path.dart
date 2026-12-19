class CategoriesPath {
  static final _instance = CategoriesPath._();

  CategoriesPath._();

  factory CategoriesPath() => _instance;

  /// "Planejamento" tab of the bottom bar, opened on the categories tab.
  final String categories = "/categories";

  /// Query parameter that chooses the tab of [categories].
  final String tabParameter = "tab";

  /// Value of [tabParameter] that opens the goals tab.
  final String goalsTab = "goals";

  /// "Planejamento" opened on the goals tab.
  String get goals => "$categories?$tabParameter=$goalsTab";

  final String addCategory = "/add-category";
  final String goalForm = "/goal-form";
}
