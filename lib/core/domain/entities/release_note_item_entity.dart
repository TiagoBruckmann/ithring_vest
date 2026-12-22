import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

/// One change of a version in the release notes; [text] is already in the user's language.
class ReleaseNoteItemEntity extends Equatable {
  final ReleaseNoteTypeEnum type;
  final String text;
  const ReleaseNoteItemEntity({ required this.type, required this.text });

  @override
  List<Object?> get props => [type, text];
}
