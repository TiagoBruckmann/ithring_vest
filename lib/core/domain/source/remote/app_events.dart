import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:ithring_vest/session.dart';
import 'package:new_version_plus/new_version_plus.dart';

class AppEvents {

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  Future<void> sendScreen( String screenName, { String? params } ) async {
    await _analytics.logScreenView(
        screenName: screenName,
        parameters: {
          "params": params ?? "",
        }
    );
  }

  Future<void> sharedSuccessEvent( String eventName, String success ) async {
    final params = {
      "success": success,
    };

    await _logEvent(eventName, params);
  }

  Future<void> sharedErrorEvent( String eventName, String error ) async {
    final params = {
      "error": error,
    };

    await _logEvent(eventName, params);
  }

  Future<void> sharedEvent( String eventName ) async => _logEvent(eventName, {});

  Future<void> sharedEventString( String eventName, String param ) async {
    final params = {
      "data": param,
    };

    await _logEvent(eventName, params);
  }

  Future<void> login( String loginMethod, Map<String, String> params ) async{
    Session.logs.successLog("auth_login => $params");
    return _analytics.logSignUp(signUpMethod: loginMethod, parameters: params);
  }

  Future<void> _logEvent(String eventName, Map<String, String> params) async {

    final NewVersionPlus versionPlus = NewVersionPlus();
    final version = await versionPlus.getVersionStatus();

    if ( version != null ) {
      params.addAll({
        'app_version': version.localVersion,
      });
    }

    final DeviceInfoPlugin deviceInfoPlugin = DeviceInfoPlugin();

    String platform = "Android";
    String model = "";
    String systemVersion = "";
    if ( Platform.isIOS ) {
      final deviceInfo = await deviceInfoPlugin.iosInfo;
      platform = "IOS";
      model = deviceInfo.model;
      systemVersion = deviceInfo.systemVersion;
    } else {
      final deviceInfo = await deviceInfoPlugin.androidInfo;
      model = deviceInfo.model;
      systemVersion = deviceInfo.version.release;
    }

    params.addAll({
      'user_identifier': Session.user.id,
      'email': Session.user.email,
      'platform': platform,
      'device': model,
      'device_version': systemVersion,
    });

    await _analytics.logEvent(
      name: eventName,
      parameters: params,
    );
  }

}
