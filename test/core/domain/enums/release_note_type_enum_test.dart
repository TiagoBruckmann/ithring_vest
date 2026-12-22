import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

void main() {
  group( 'ReleaseNoteTypeEnum.fromKey', () {
    test( 'should return the type of each key of the release notes file', () {
      expect(ReleaseNoteTypeEnum.fromKey("new"), ReleaseNoteTypeEnum.newFeature);
      expect(ReleaseNoteTypeEnum.fromKey("improvement"), ReleaseNoteTypeEnum.improvement);
      expect(ReleaseNoteTypeEnum.fromKey("fix"), ReleaseNoteTypeEnum.fix);
    } );

    test( 'should throw for an unknown key', () {
      expect(() => ReleaseNoteTypeEnum.fromKey("feature"), throwsFormatException);
    } );
  } );
}
