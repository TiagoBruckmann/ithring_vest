import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';

/// What changed in one app version ("Novidades" in the settings).
class ReleaseNoteEntity extends Equatable {
  /// Semantic version, e.g. "1.2.0" (the `version` of the pubspec, without the build number).
  final String version;
  final List<ReleaseNoteItemEntity> items;
  const ReleaseNoteEntity({ required this.version, required this.items });

  /// Compares two semantic versions number by number ("1.10.0" is newer than "1.9.0");
  /// missing or non-numeric parts count as 0.
  static int compareVersions( String a, String b ) {
    final partsA = _parts(a);
    final partsB = _parts(b);
    final length = ( partsA.length > partsB.length ) ? partsA.length : partsB.length;
    for ( var i = 0; i < length; i++ ) {
      final valueA = ( i < partsA.length ) ? partsA[i] : 0;
      final valueB = ( i < partsB.length ) ? partsB[i] : 0;
      if ( valueA != valueB ) {
        return valueA.compareTo(valueB);
      }
    }

    return 0;
  }

  /// Whether this is the installed version (ignores the build number, e.g. "1.0.0+19").
  bool isVersion( String installed ) {
    return compareVersions(version, installed.split("+").first) == 0;
  }

  static List<int> _parts( String version ) {
    return version.trim().split(".").map((part) => int.tryParse(part) ?? 0).toList();
  }

  @override
  List<Object?> get props => [version, items];
}
