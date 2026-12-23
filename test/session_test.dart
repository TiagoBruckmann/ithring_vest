import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_logs.dart';
import 'package:ithring_vest/core/domain/source/local/local_storage.dart';
import 'package:ithring_vest/core/domain/source/remote/app_events.dart';
import 'package:ithring_vest/core/domain/source/remote/crash.dart';
import 'package:ithring_vest/core/domain/source/remote/performance.dart';
import 'package:ithring_vest/core/routes/navigation.dart';
import 'package:ithring_vest/core/services/notification_service.dart';
import 'package:ithring_vest/core/utils/fields_validation_utils.dart';
import 'package:ithring_vest/core/utils/shared_utils.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:ithring_vest/design_system/formatters/fields_formatter.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/firebase_platform_mocks.dart';
import 'helpers/fixtures/user_fixtures.dart';

void main() {
  setUpAll( () async {
    await setupFirebasePlatformMocks();
  } );

  group( 'Session', () {
    test( 'should expose one instance of each infrastructure service', () {
      // Assert
      expect( Session.globalContext, isA<GlobalKey<NavigatorState>>() );
      expect( Session.fieldsValidation, isA<FieldsValidationUtils>() );
      expect( Session.fieldsFormatter, isA<FieldsFormatter>() );
      expect( Session.coinFormatter, isA<CoinFormatter>() );
      expect( Session.notifications, isA<NotificationServices>() );
      expect( Session.localStorage, isA<LocalStorage>() );
      expect( Session.performance, isA<Performance>() );
      expect( Session.navigation, isA<Navigation>() );
      expect( Session.utils, isA<SharedUtils>() );
      expect( Session.appEvents, isA<AppEvents>() );
      expect( Session.logs, isA<AppLogs>() );
      expect( Session.crash, isA<Crash>() );
      expect( Session.coinFormatter, same( Session.coinFormatter ) );
    } );

    test( 'should start without user and allow replacing it', () {
      // Assert
      expect( Session.user, UserEntity.empty() );

      // Act
      Session.user = buildUser();
      addTearDown( () => Session.user = UserEntity.empty() );

      // Assert
      expect( Session.user.id, 'uid' );
    } );
  } );
}
