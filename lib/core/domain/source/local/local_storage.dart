import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalStorage {
  final _secureStorage = const FlutterSecureStorage();

  static const _rememberLoginKey = "remember_login";
  static const _loginEmailKey = "login_email";

  Future<void> saveRememberLogin( bool value ) async {
    await _secureStorage.write(key: _rememberLoginKey, value: value.toString());
  }

  Future<bool> getRememberLogin() async {
    return bool.tryParse(await _secureStorage.read(key: _rememberLoginKey) ?? "true") ?? true;
  }

  Future<void> saveLoginEmail( String email ) async {
    await _secureStorage.write(key: _loginEmailKey, value: email);
  }

  Future<String> getLoginEmail() async {
    return await _secureStorage.read(key: _loginEmailKey) ?? "";
  }

  Future<void> deleteLoginEmail() async {
    await _secureStorage.delete(key: _loginEmailKey);
  }

  Future <void> clearLoginData() async {
    await Future.wait([
      _secureStorage.delete(key: _rememberLoginKey),
      _secureStorage.delete(key: _loginEmailKey),
    ]);
  }

}
