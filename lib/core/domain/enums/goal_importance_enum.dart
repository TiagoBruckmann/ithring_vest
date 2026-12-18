/// Importance of a financial goal, used as the weight of its progress
/// (docs/financial-health-engine.md §4.5.1).
enum GoalImportanceEnum {
  high("high", 3),
  medium("medium", 2),
  low("low", 1);

  /// Value persisted in the goal document and used as i18n key suffix.
  final String key;
  final int weight;

  const GoalImportanceEnum( this.key, this.weight );

  static GoalImportanceEnum fromKey( String key ) {
    return GoalImportanceEnum.values.firstWhere(
      (importance) => importance.key == key,
      orElse: () => throw FormatException("Unknown goal importance: $key"),
    );
  }
}
