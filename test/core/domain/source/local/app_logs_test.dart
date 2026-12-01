import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/app_logs.dart';

void main() {
  late AppLogs logs;
  late List<String> printed;
  late DebugPrintCallback originalDebugPrint;

  setUp( () {
    logs = AppLogs();
    printed = [];
    originalDebugPrint = debugPrint;
    debugPrint = ( String? message, { int? wrapWidth } ) => printed.add(message ?? "");
  } );

  tearDown( () {
    debugPrint = originalDebugPrint;
  } );

  group( 'AppLogs', () {
    test( 'should print a green success log to the console', () {
      // Act
      logs.successLog( 'accounts loaded' );

      // Assert
      expect( printed, ["\x1B[32m✔ accounts loaded\x1B[0m"] );
    } );

    test( 'should print a red error log to the console', () {
      // Act
      logs.errorLog( 'accounts failed' );

      // Assert
      expect( printed, ["\x1B[31m✘ accounts failed\x1B[0m"] );
    } );
  } );
}
