class SettingsPath {
  static final _instance = SettingsPath._();

  SettingsPath._();

  factory SettingsPath() => _instance;

  final String settings = "/settings";
  final String releaseNotes = "/settings/release-notes";
}
