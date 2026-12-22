/// Kind of a change in the release notes (`assets/release_notes/{language}.json`).
enum ReleaseNoteTypeEnum {
  newFeature("new"),
  improvement("improvement"),
  fix("fix");

  /// Value used in the release notes file and as i18n key suffix.
  final String key;

  const ReleaseNoteTypeEnum( this.key );

  static ReleaseNoteTypeEnum fromKey( String key ) {
    return ReleaseNoteTypeEnum.values.firstWhere(
      (type) => type.key == key,
      orElse: () => throw FormatException("Unknown release note type: $key"),
    );
  }
}
