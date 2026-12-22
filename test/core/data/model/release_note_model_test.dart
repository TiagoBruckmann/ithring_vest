import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/release_note_model.dart';
import 'package:ithring_vest/core/domain/enums/release_note_type_enum.dart';

void main() {
  group( 'ReleaseNoteModel.fromJson', () {
    test( 'should read the version and its changes in order', () {
      // Act
      final model = ReleaseNoteModel.fromJson({
        "version": "1.2.0",
        "items": [
          { "type": "new", "text": "A" },
          { "type": "fix", "text": "B" },
        ],
      });

      // Assert
      expect(model.version, "1.2.0");
      expect(model.items.map((item) => ( item.type, item.text )), const [
        ( ReleaseNoteTypeEnum.newFeature, "A" ),
        ( ReleaseNoteTypeEnum.fix, "B" ),
      ]);
    } );

    test( 'should throw when a required field is missing or the type is unknown', () {
      expect(() => ReleaseNoteModel.fromJson({ "items": <dynamic>[] }), throwsA(isA<TypeError>()));
      expect(() => ReleaseNoteModel.fromJson({ "version": "1.0.0" }), throwsA(isA<TypeError>()));
      expect(
        () => ReleaseNoteModel.fromJson({ "version": "1.0.0", "items": [{ "type": "other", "text": "A" }] }),
        throwsFormatException,
      );
    } );
  } );
}
