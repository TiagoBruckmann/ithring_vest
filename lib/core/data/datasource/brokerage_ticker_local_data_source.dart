import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';

/// Tickers typed by the user for the securities of the brokerage notes (e.g. "PETROBRAS PN N2" ->
/// "PETR4"), kept on the device to suggest them in the next imports. Only one user is kept: the
/// tickers saved by another user are ignored.
abstract class BrokerageTickerLocalDataSource {
  Future<Map<String, String>> getTickers();
  Future<void> saveTickers( Map<String, String> tickers );
  Future<void> clear();
}

@Injectable(as: BrokerageTickerLocalDataSource)
class BrokerageTickerLocalDataSourceImpl implements BrokerageTickerLocalDataSource {
  final FlutterSecureStorage _storage;
  final FirebaseUtils _utils;
  BrokerageTickerLocalDataSourceImpl( this._storage, this._utils );

  static const moduleName = "BrokerageTickers";
  static const storageKey = "brokerage_tickers";

  /// The memory is only a convenience: a value that cannot be read is discarded.
  @override
  Future<Map<String, String>> getTickers() async {
    final userId = _utils.validateUser(moduleName);
    try {
      final value = await _storage.read(key: storageKey);
      if ( value == null || value.trim().isEmpty ) {
        return {};
      }

      final json = jsonDecode(value) as Map<String, dynamic>;
      if ( json["uid"] != userId ) {
        return {};
      }

      return ( json["tickers"] as Map<String, dynamic> ).map((security, ticker) => MapEntry(security, ticker as String));
    } on FormatException {
      return {};
    } on TypeError {
      return {};
    }
  }

  /// Adds [tickers] to the memory (a security typed again keeps the latest ticker).
  @override
  Future<void> saveTickers( Map<String, String> tickers ) async {
    final userId = _utils.validateUser(moduleName);
    final current = await getTickers();
    await _storage.write(key: storageKey, value: jsonEncode({
      "uid": userId,
      "tickers": { ...current, ...tickers },
    }));
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: storageKey);
  }
}
