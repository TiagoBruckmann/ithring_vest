import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpCard( WidgetTester tester, PillarResultEntity pillar, { VoidCallback? onTap } ) async {
    await pumpApp(tester, Scaffold(body: PillarCardWidget(key: UniqueKey(), pillar: pillar, onTap: onTap ?? () {})));
  }

  LinearProgressIndicator bar( WidgetTester tester ) => tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));

  Finder semanticsWithLabel( String label ) {
    return find.byWidgetPredicate(( widget ) => widget is Semantics && widget.properties.label == label);
  }

  group( 'PillarCardWidget', () {
    testWidgets( 'should show a high pillar with its points, bar and message', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(score: 7000));

      // Assert
      final context = tester.element(find.byType(PillarCardWidget));
      expect(find.text("Segurança Financeira"), findsOneWidget);
      expect(find.text("70 / 100"), findsOneWidget);
      expect(find.text("Você está preparado para imprevistos."), findsOneWidget);
      expect(find.text("Alguns indicadores ainda não têm dados."), findsNothing);
      expect(bar(tester).value, 0.7);
      expect(bar(tester).color, AppSemanticColors.of(context).pillarSecurity);
      expect(semanticsWithLabel("Segurança Financeira, Pontuação 70 de 100"), findsOneWidget);
    } );

    testWidgets( 'should show the medium message from 50 to 69 points', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(pillar: FinancialHealthPillarEnum.control, score: 6949));

      // Assert
      expect(find.text("69 / 100"), findsOneWidget);
      expect(find.text("Seus gastos estão quase equilibrados."), findsOneWidget);
    } );

    testWidgets( 'should show the medium message at 50 points', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(pillar: FinancialHealthPillarEnum.credit, score: 5000));

      // Assert
      expect(find.text("O uso do crédito merece atenção."), findsOneWidget);
    } );

    testWidgets( 'should show the low message below 50 points', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(pillar: FinancialHealthPillarEnum.wealth, score: 4949));

      // Assert
      expect(find.text("49 / 100"), findsOneWidget);
      expect(find.text("Pequenos aportes regulares fazem diferença."), findsOneWidget);
    } );

    testWidgets( 'should show a pending pillar without points and without the partial note', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(
        pillar: FinancialHealthPillarEnum.planning,
        score: null,
        indicators: [buildIndicator(indicator: FinancialHealthIndicatorEnum.goalProgress, status: IndicatorStatusEnum.insufficientData, score: null, value: null)],
      ));

      // Assert
      expect(find.text("— / 100"), findsOneWidget);
      expect(find.text("Ainda não há dados para avaliar este pilar."), findsOneWidget);
      expect(find.text("Alguns indicadores ainda não têm dados."), findsNothing);
      expect(bar(tester).value, 0);
      expect(semanticsWithLabel("Planejamento Financeiro, Dados insuficientes"), findsOneWidget);
    } );

    testWidgets( 'should flag a partial pillar with a score', ( tester ) async {
      // Act
      await pumpCard(tester, buildPillar(indicators: [
        buildIndicator(),
        buildIndicator(indicator: FinancialHealthIndicatorEnum.incomeStability, status: IndicatorStatusEnum.error, score: null, value: null),
      ]));

      // Assert
      expect(find.text("Alguns indicadores ainda não têm dados."), findsOneWidget);
    } );

    testWidgets( 'should call onTap when the card is tapped', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpCard(tester, buildPillar(), onTap: () => taps++);

      // Act
      await tester.tap(find.byType(PillarCardWidget));
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
    } );
  } );
}
