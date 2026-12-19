@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures/financial_health_fixtures.dart';
import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  late MockFinancialHealthMobx healthMobx;

  setUp( () {
    healthMobx = MockFinancialHealthMobx();
    getIt
      ..registerSingleton<FinancialHealthMobx>( healthMobx )
      ..registerSingleton<UserMobx>( MockUserMobx() );
    when( () => healthMobx.loadResult ).thenReturn( null );
    when( () => healthMobx.evaluation ).thenReturn( buildEvaluation( score: 62, isComplete: false, dataConfidence: 70 ) );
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
