import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/app_info.dart';

import '../../../../helpers/plugin_channel_mocks.dart';

void main() {
  setUp( setupPluginChannelMocks );

  group( 'AppInfo', () {
    test( 'should return the installed version without the build number', () async {
      // Arrange: tear-off so the const constructor runs at runtime (DI builds it with a const call).
      const create = AppInfo.new;

      // Act
      final version = await create().version();

      // Assert
      expect(version, "1.0.0");
    } );
  } );
}
