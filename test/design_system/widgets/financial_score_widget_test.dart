import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/financial_health_path.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures/financial_health_fixtures.dart';
import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  late MockFinancialHealthMobx healthMobx;
  late MockUserMobx userMobx;

  final healthPath = FinancialHealthPath().financialHealth;

  setUp( () {
    healthMobx = MockFinancialHealthMobx();
    userMobx = MockUserMobx();
    getIt
      ..registerSingleton<FinancialHealthMobx>( healthMobx )
      ..registerSingleton<UserMobx>( userMobx );
    when( () => healthMobx.loadResult ).thenReturn( null );
    when( () => userMobx.loadUserData( forceRefresh: any( named: 'forceRefresh' ) ) ).thenAnswer( ( _ ) async {} );
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  void stubEvaluation( FinancialHealthEvaluationEntity? evaluation ) {
    when( () => healthMobx.evaluation ).thenReturn( evaluation );
  }

  CircularProgressPainterWidget painter( WidgetTester tester ) {
    return tester.widget<CustomPaint>(
      find.byWidgetPredicate( ( widget ) => widget is CustomPaint && widget.painter is CircularProgressPainterWidget ),
    ).painter! as CircularProgressPainterWidget;
  }

  Finder semanticsWithLabel( String label ) {
    return find.byWidgetPredicate( ( widget ) => widget is Semantics && widget.properties.label == label );
  }

  AppSemanticColors colors( WidgetTester tester ) => AppSemanticColors.of( tester.element( find.byType( FinancialScoreWidget ) ) );

  group( 'FinancialScoreWidget', () {
    testWidgets( 'should show a loading indicator while the evaluation is not ready', ( tester ) async {
      // Arrange
      stubEvaluation( null );

      // Act
      await pumpAppDeferred( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.byType( CircularProgressIndicator ), findsOneWidget );
      expect( find.text( 'Tentar novamente' ), findsNothing );
    } );

    testWidgets( 'should show the error and reload the user data on retry when the load failed', ( tester ) async {
      // Arrange
      stubEvaluation( null );
      when( () => healthMobx.loadResult ).thenReturn( const StoreFailure( 'toast.error.server' ) );
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );
      expect( find.text( 'Não foi possível carregar sua saúde financeira.' ), findsOneWidget );

      // Act
      await tester.tap( find.text( 'Tentar novamente' ) );
      await tester.pump();

      // Assert
      verify( () => userMobx.loadUserData( forceRefresh: true ) ).called( 1 );
      expect( find.byType( CircularProgressIndicator ), findsNothing );
    } );

    testWidgets( 'should show a very good score with its color and message', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: 95 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( 'SAÚDE FINANCEIRA' ), findsOneWidget );
      expect( find.text( '95' ), findsOneWidget );
      expect( find.text( '/100' ), findsOneWidget );
      expect( find.text( 'Excelente!' ), findsOneWidget );
      expect( find.text( 'Você está mandando muito bem.' ), findsOneWidget );
      expect( find.text( 'Avaliação incompleta' ), findsNothing );
      expect( find.byType( OutlinedButton ), findsNothing );
      expect( painter( tester ).progress, 0.95 );
      expect( painter( tester ).primaryColor, colors( tester ).healthGood );
      expect( semanticsWithLabel( 'Pontuação 95 de 100' ), findsOneWidget );
    } );

    testWidgets( 'should show a good score with the good color', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: 70 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( 'Você está indo bem' ), findsOneWidget );
      expect( painter( tester ).primaryColor, colors( tester ).healthGood );
    } );

    testWidgets( 'should show an average score with the average color', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: 50 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( 'No caminho certo' ), findsOneWidget );
      expect( find.text( 'Alguns ajustes podem fazer diferença.' ), findsOneWidget );
      expect( painter( tester ).primaryColor, colors( tester ).healthAverage );
    } );

    testWidgets( 'should show a bad score with the bad color', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: 49 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( 'Vamos reorganizar' ), findsOneWidget );
      expect( painter( tester ).primaryColor, colors( tester ).healthBad );
    } );

    testWidgets( 'should show a dash and the pending level when there is no score', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: null, isComplete: false, dataConfidence: 0 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( '—' ), findsOneWidget );
      expect( find.text( 'Ainda não há dados suficientes' ), findsOneWidget );
      expect( find.text( 'Registre seus lançamentos para começar.' ), findsOneWidget );
      // Without a score there is nothing partial to flag.
      expect( find.text( 'Avaliação incompleta' ), findsNothing );
      expect( painter( tester ).progress, 0 );
      expect( semanticsWithLabel( 'Sem pontuação' ), findsOneWidget );
    } );

    testWidgets( 'should flag an incomplete evaluation with a score', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation( score: 62, isComplete: false, dataConfidence: 60 ) );

      // Act
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ) );

      // Assert
      expect( find.text( '62' ), findsOneWidget );
      expect( find.text( 'Avaliação incompleta' ), findsOneWidget );
    } );

    testWidgets( 'should open the financial health screen when the card is tapped', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation() );
      await pumpApp( tester, const Scaffold( body: FinancialScoreWidget() ), routes: [healthPath] );

      // Act
      await tester.tap( find.text( 'SAÚDE FINANCEIRA' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( healthPath ) ), findsOneWidget );
    } );

    testWidgets( 'should open the financial health screen from the details button', ( tester ) async {
      // Arrange
      stubEvaluation( buildEvaluation() );
      // Non const on purpose: the constructor line is only executed by a runtime instance (coverage).
      const showDetails = true;
      await pumpApp( tester, Scaffold( body: FinancialScoreWidget( key: UniqueKey(), showSeeDetailsBtn: showDetails ) ), routes: [healthPath] );

      // Act
      await tester.tap( find.widgetWithText( OutlinedButton, 'Ver detalhes' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( routePlaceholder( healthPath ) ), findsOneWidget );
    } );
  } );
}
