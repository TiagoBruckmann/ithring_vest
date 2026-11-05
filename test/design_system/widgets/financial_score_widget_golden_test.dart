@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  late MockUserMobx userMobx;

  setUp( () {
    userMobx = MockUserMobx();
    getIt.registerSingleton<UserMobx>( userMobx );
    when( () => userMobx.isFinancialHealthReady ).thenReturn( true );
    when( () => userMobx.financialHealth ).thenReturn(
      const UserFinancialHealth( 'right_way', 62, detailedMessage: 'emergency_reserve_not_enough' ),
    );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'FinancialScoreWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const FinancialScoreWidget( showSeeDetailsBtn: true ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/financial_score_widget_${entry.key}.png' ) );
    } );
  }
}
