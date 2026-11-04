import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

/// In-memory replacement for flutter_secure_storage in tests. Returns the backing map.
Map<String, String> mockSecureStorage([ Map<String, String>? initial ]) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = <String, String>{...?initial};

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, ( call ) async {
    final args = ( call.arguments as Map<Object?, Object?>? ) ?? {};
    final key = args['key'] as String?;

    switch ( call.method ) {
      case 'read':
        return storage[key];
      case 'write':
        if ( key != null ) {
          storage[key] = args['value'] as String? ?? "";
        }
        return null;
      case 'delete':
        storage.remove(key);
        return null;
      case 'containsKey':
        return storage.containsKey(key);
      case 'readAll':
        return storage;
      case 'deleteAll':
        storage.clear();
        return null;
    }

    return null;
  });

  return storage;
}
