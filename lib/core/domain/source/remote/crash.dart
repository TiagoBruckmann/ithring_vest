import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/services.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class Crash {
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  Future<void> userConnected( String userId ) async {
    if ( _crashlytics.isCrashlyticsCollectionEnabled ) {
      await _crashlytics.setUserIdentifier(userId);
    }
  }

  void onError( String customKey, { Object? error, StackTrace? stackTrace } ) {
    Session.logs.errorLog("onError_crashlytics => $customKey - error => $error - stackTrace => $stackTrace");

    if ( _crashlytics.isCrashlyticsCollectionEnabled ) {
      // The raw error may contain user data; Analytics only receives the error key.
      Session.appEvents.sharedEvent(_eventName(customKey));

      _crashlytics.recordError(error, stackTrace);
      _crashlytics.setCustomKey("error_message", customKey);
    }
  }

  /// Analytics event names accept only letters, numbers and "_" (max. 40 characters).
  String _eventName( String key ) {
    final name = "error_${key.replaceAll(RegExp(r'[^A-Za-z0-9_]'), "_")}";
    return ( name.length > 40 ) ? name.substring(0, 40) : name;
  }

  void log( PlatformException exception ) {
    if ( _crashlytics.isCrashlyticsCollectionEnabled ) {
      final map = {
        "code": exception.code,
        "message": exception.message,
        "details": exception.details,
        "stacktrace": exception.stacktrace,
      };
      Session.logs.errorLog("log_crashlytics => $map");
      Session.appEvents.sharedEvent(_eventName(exception.code));

      _crashlytics.log("${exception.code} - ${exception.details}");
      _crashlytics.setCustomKey("error_message", map.toString());
    }

    FlutterError.reportError(
      FlutterErrorDetails(
        exception: exception,
        library: "${exception.message}",
        context: ErrorSummary("${exception.details}"),
      ),
    );
  }

}
