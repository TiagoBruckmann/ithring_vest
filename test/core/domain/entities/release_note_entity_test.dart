import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

void main() {
  group( 'ReleaseNoteEntity.compareVersions', () {
    test( 'should compare number by number, not as text', () {
      expect(ReleaseNoteEntity.compareVersions("1.10.0", "1.9.0"), greaterThan(0));
      expect(ReleaseNoteEntity.compareVersions("1.9.0", "1.10.0"), lessThan(0));
      expect(ReleaseNoteEntity.compareVersions("2.0.0", "1.99.99"), greaterThan(0));
    } );

    test( 'should treat missing and non-numeric parts as zero', () {
      expect(ReleaseNoteEntity.compareVersions("1.0", "1.0.0"), 0);
      expect(ReleaseNoteEntity.compareVersions("1.0.0", "1"), 0);
      expect(ReleaseNoteEntity.compareVersions("1.x.1", "1.0.1"), 0);
      expect(ReleaseNoteEntity.compareVersions(" 1.2.0 ", "1.2.0"), 0);
    } );
  } );

  group( 'ReleaseNoteEntity.isVersion', () {
    const note = ReleaseNoteEntity(version: "1.0.0", items: []);

    test( 'should match the installed version ignoring the build number', () {
      expect(note.isVersion("1.0.0"), isTrue);
      expect(note.isVersion("1.0.0+19"), isTrue);
    } );

    test( 'should not match another version', () {
      expect(note.isVersion("1.0.1"), isFalse);
      expect(note.isVersion(""), isFalse);
    } );
  } );

  group( 'ReleaseNoteEntity props', () {
    test( 'should compare by version and items', () {
      const item = ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.fix, text: "a");
      expect(const ReleaseNoteEntity(version: "1.0.0", items: [item]), const ReleaseNoteEntity(version: "1.0.0", items: [item]));
      expect(const ReleaseNoteEntity(version: "1.0.0", items: [item]), isNot(const ReleaseNoteEntity(version: "1.0.0", items: [])));
      expect(item, isNot(const ReleaseNoteItemEntity(type: ReleaseNoteTypeEnum.newFeature, text: "a")));
    } );
  } );
}
