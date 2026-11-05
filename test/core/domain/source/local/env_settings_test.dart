import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/env_settings.dart';

void main() {
  group( 'EnvSettings', () {
    test( 'should fall back to the placeholder values when no --dart-define is informed', () {
      // Assert (tests never read the real .env)
      expect( EnvSettings.env, 'WITHOUT_ENV' );
      expect( EnvSettings.baseUrl, 'WITHOUT_BASE_URL' );
      expect( EnvSettings.clientName, 'WITHOUT_CLIENT_NAME' );
      expect( EnvSettings.xApiKey, 'WITHOUT_X_API_KEY' );
      expect( EnvSettings.onesignalAppId, 'WITHOUT_ONESIGNAL_APP_ID' );
      expect( EnvSettings.awesome, 'WITHOUT_AWESOME_API_URL' );
      expect( EnvSettings.basicAuthToken, 'WITHOUT_AWESOME_API_KEY' );
    } );
  } );
}
