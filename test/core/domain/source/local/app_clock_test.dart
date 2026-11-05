import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';

void main() {
  group( 'AppClock.now', () {
    test( 'should return the current local date and time', () {
      // Arrange: tear-off so the const constructor runs at runtime (DI builds it with a const call).
      const create = AppClock.new;
      final before = DateTime.now();

      // Act
      final now = create().now();

      // Assert
      expect( now.isUtc, isFalse );
      expect( now.isBefore( before ), isFalse );
      expect( now.isAfter( DateTime.now() ), isFalse );
    } );
  } );
}
