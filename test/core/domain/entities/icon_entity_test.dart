import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';

void main() {
  group( 'IconEntity', () {
    test( 'should compare by code point, font family and color', () {
      // Arrange
      // Non-const instances so the constructor runs at runtime.
      final codePoint = int.parse("57520");
      final icon = IconEntity(codePoint: codePoint, fontFamily: "MaterialIcons", color: 1);

      // Act / Assert
      expect(icon, IconEntity(codePoint: codePoint, fontFamily: "MaterialIcons", color: 1));
      expect(icon == IconEntity(codePoint: codePoint, fontFamily: "MaterialIcons"), isFalse);
      expect(IconEntity(codePoint: codePoint, fontFamily: "MaterialIcons").color, isNull);
      expect(icon.props, [57520, "MaterialIcons", 1]);
    } );
  } );
}
