import 'package:ithring_vest/core/domain/entities/icon_entity.dart';

class IconModel {

  /// Reads the `icon`, `icon_font_family` and `icon_color` fields. Returns null when the
  /// document has no icon (or an incomplete one), so the UI can use its fallback.
  static IconEntity? tryFromJson( Map<String, dynamic> json ) {
    final codePoint = json["icon"] as int?;
    final fontFamily = json["icon_font_family"] as String?;
    if ( codePoint == null || fontFamily == null || fontFamily.trim().isEmpty ) {
      return null;
    }

    return IconEntity(
      codePoint: codePoint,
      fontFamily: fontFamily,
      color: json["icon_color"] as int?,
    );
  }

}
