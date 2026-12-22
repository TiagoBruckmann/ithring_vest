import 'package:ithring_vest/core/data/model/release_note_item_model.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';

class ReleaseNoteModel extends ReleaseNoteEntity {
  const ReleaseNoteModel({ required super.version, required super.items });

  factory ReleaseNoteModel.fromJson( Map<String, dynamic> json ) {
    return ReleaseNoteModel(
      version: json["version"] as String,
      items: ( json["items"] as List<dynamic> )
        .map((item) => ReleaseNoteItemModel.fromJson(item as Map<String, dynamic>))
        .toList(),
    );
  }
}
