import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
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
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  void stubHealth( UserFinancialHealth health ) {
    when( () => userMobx.isFinancialHealthReady ).thenReturn( true );
    when( () => userMobx.financialHealth ).thenReturn( health );
  }

  CircularProgressPainterWidget painter( WidgetTester tester ) {
    return tester.widget<CustomPaint>(
      find.byWidgetPredicate( ( widget ) => widget is CustomPaint && widget.painter is CircularProgressPainterWidget ),
    ).painter! as CircularProgressPainterWidget;
  }

  ThemeData theme( WidgetTester tester ) => Theme.of( tester.element( find.byType( FinancialScoreWidget ) ) );

  group( 'FinancialScoreWidget', () {
    testWidgets( 'should show a loading indicator while the data is not ready', ( tester ) async {
      // Arrange
      when( () => userMobx.isFinancialHealthReady ).thenReturn( false );

      // Act
      await pumpAppDeferred( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.byType( CircularProgressIndicator ), findsOneWidget );
      verifyNever( () => userMobx.financialHealth );
    } );

    testWidgets( 'should show a good score with the level subtitle', ( tester ) async {
      // Arrange
      stubHealth( const UserFinancialHealth( 'good', 30 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( '30' ), findsOneWidget );
      expect( find.text( '/100' ), findsOneWidget );
      expect( find.text( 'Muito bom! 🎉' ), findsOneWidget );
      expect( find.text( 'Você está no caminho certo. Continue assim para alcançar seus objetivos.' ), findsOneWidget );
      expect( painter( tester ).progress, 0.3 );
      expect( painter( tester ).primaryColor, theme( tester ).primaryColor );
      expect( find.byType( OutlinedButton ), findsNothing );
    } );

    testWidgets( 'should use the warning color when the score is between 51 and 80', ( tester ) async {
      // Arrange
      stubHealth( const UserFinancialHealth( 'right_way', 51 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( painter( tester ).primaryColor, theme( tester ).colorScheme.onTertiary );
      expect( find.text( 'Você está evoluindo! 🚀' ), findsOneWidget );
    } );

    testWidgets( 'should keep the primary color at the boundary of 50', ( tester ) async {
      // Arrange
      stubHealth( const UserFinancialHealth( 'good', 50 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( painter( tester ).primaryColor, theme( tester ).primaryColor );
    } );

    testWidgets( 'should use the error color and the detailed message when the score is above 80', ( tester ) async {
      // Arrange
      stubHealth( const UserFinancialHealth( 'bad_score', 81, detailedMessage: 'no_emergency_reserve' ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( painter( tester ).primaryColor, theme( tester ).colorScheme.error );
      expect( find.textContaining( 'Você ainda não criou uma reserva de emergência.' ), findsOneWidget );
      expect( find.textContaining( 'Seus gastos estão acima do recomendado' ), findsNothing );
    } );

    testWidgets( 'should show the coming soon toast when the details button is tapped', ( tester ) async {
      // Arrange
      stubHealth( const UserFinancialHealth( 'good', 0 ) );
      // Non const on purpose: the constructor line is only executed by a runtime instance (coverage).
      const showDetails = true;
      await pumpApp( tester, Scaffold( body: FinancialScoreWidget( key: UniqueKey(), showSeeDetailsBtn: showDetails ) ) );

      // Act
      await tester.tap( find.byType( OutlinedButton ) );
      await tester.pump();

      // Assert
      expect( find.text( 'Ver detalhes' ), findsOneWidget );
      expect( find.text( 'Em breve.' ), findsOneWidget );
      expect( find.byType( FinancialScoreWidget ), findsOneWidget );
      await settleToasts( tester );
    } );
  } );
}
