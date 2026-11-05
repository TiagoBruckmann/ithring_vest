import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/app_logs.dart';

void main() {
  late AppLogs logs;

  setUp( () {
    logs = AppLogs();
  } );

  group( 'AppLogs', () {
    test( 'should write a success log without throwing', () {
      // Act / Assert
      expect( () => logs.successLog( 'accounts loaded' ), returnsNormally );
    } );

    test( 'should write an error log without throwing', () {
      // Act / Assert
      expect( () => logs.errorLog( 'accounts failed' ), returnsNormally );
    } );
  } );
}
