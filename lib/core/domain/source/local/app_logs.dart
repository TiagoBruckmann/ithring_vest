import 'package:flutter/foundation.dart';

/// Debug-only console logs (shown in the `flutter run` terminal and in the IDE console).
/// Never log sensitive data (amounts, e-mail, tokens, PII).
class AppLogs {

  void successLog( String message ) => _safePrint("\x1B[32m✔ $message\x1B[0m");
  void errorLog( String message ) => _safePrint("\x1B[31m✘ $message\x1B[0m");

  static void _safePrint( String value ) {
    if ( kDebugMode ) {
      debugPrint(value);
    }
  }

}
