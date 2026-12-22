import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

class ReleaseNoteItemModel extends ReleaseNoteItemEntity {
  const ReleaseNoteItemModel({ required super.type, required super.text });

  factory ReleaseNoteItemModel.fromJson( Map<String, dynamic> json ) {
    return ReleaseNoteItemModel(
      type: ReleaseNoteTypeEnum.fromKey(json["type"] as String),
      text: json["text"] as String,
    );
  }
}
