class ReleasesPath {
  static final _instance = ReleasesPath._();

  ReleasesPath._();

  factory ReleasesPath() => _instance;

  final String createRelease = "/create-release";
  final String releases = "/releases";
  final String releaseDetail = "/release-detail";
  final String editRelease = "/edit-release";
  final String importBrokerageNote = "/import-brokerage-note";
}
