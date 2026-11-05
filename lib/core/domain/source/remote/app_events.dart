import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:ithring_vest/session.dart';
import 'package:new_version_plus/new_version_plus.dart';

class AppEvents {

  AppEvents( { NewVersionPlus? versionPlus, DeviceInfoPlugin? deviceInfo } )
      : _versionPlus = versionPlus ?? NewVersionPlus(),
        _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final NewVersionPlus _versionPlus;
  final DeviceInfoPlugin _deviceInfo;

  /// Device data does not change while the app runs; read once instead of on every event
  /// (the version check queries the store).
  Map<String, String>? _deviceParams;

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
    return _analytics.logSignUp(signUpMethod: loginMethod, parameters: params);
  }

  Future<void> _logEvent(String eventName, Map<String, String> params) async {
    params.addAll(await _getDeviceParams());

    // Only the uid identifies the user: never e-mail, name or financial values (PII).
    params['user_identifier'] = Session.user.id;

    await _analytics.logEvent(
      name: eventName,
      parameters: params,
    );
  }

  Future<Map<String, String>> _getDeviceParams() async {
    final cached = _deviceParams;
    if ( cached != null ) {
      return cached;
    }

    final Map<String, String> params = {};

    final version = await _versionPlus.getVersionStatus();
    if ( version != null ) {
      params['app_version'] = version.localVersion;
    }

    String platform = "Android";
    String model = "";
    String systemVersion = "";
    if ( defaultTargetPlatform == TargetPlatform.iOS ) {
      final deviceInfo = await _deviceInfo.iosInfo;
      platform = "IOS";
      model = deviceInfo.model;
      systemVersion = deviceInfo.systemVersion;
    } else {
      final deviceInfo = await _deviceInfo.androidInfo;
      model = deviceInfo.model;
      systemVersion = deviceInfo.version.release;
    }

    params.addAll({
      'platform': platform,
      'device': model,
      'device_version': systemVersion,
    });

    _deviceParams = params;
    return params;
  }

}
