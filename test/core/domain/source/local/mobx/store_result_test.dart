import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';

void main() {
  group( 'StoreResult', () {
    test( 'should keep the i18n key and distinguish success from failure', () {
      // Arrange
      final key = "toast.key".trim();

      // Act
      final StoreResult success = StoreSuccess(key);
      final StoreResult failure = StoreFailure(key);

      // Assert
      expect(success.message, "toast.key");
      expect(failure.message, "toast.key");
      expect(switch ( success ) { StoreSuccess() => "success", StoreFailure() => "failure" }, "success");
      expect(switch ( failure ) { StoreSuccess() => "success", StoreFailure() => "failure" }, "failure");
    } );

    test( 'should create a new instance for repeated messages so reactions fire again', () {
      // Act
      final first = StoreSuccess("toast.key".trim());
      final second = StoreSuccess("toast.key".trim());

      // Assert
      expect(identical(first, second), isFalse);
    } );
  } );
}
