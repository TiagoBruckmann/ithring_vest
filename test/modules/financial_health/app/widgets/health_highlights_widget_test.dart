import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_highlights_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'HealthHighlightsWidget', () {
    testWidgets( 'should show the empty messages without strengths nor improvements', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthHighlightsWidget(key: UniqueKey(), strengths: const [], improvements: const [])));

      // Assert
      expect(find.text("Pontos positivos"), findsOneWidget);
      expect(find.text("Pontos a melhorar"), findsOneWidget);
      expect(find.text("Os destaques aparecem conforme seus indicadores evoluem."), findsOneWidget);
      expect(find.text("Nenhum ponto de atenção no momento."), findsOneWidget);
    } );

    testWidgets( 'should list every strength and improvement', ( tester ) async {
      // Act
      await pumpApp(tester, const Scaffold(
        body: SingleChildScrollView(
          child: HealthHighlightsWidget(
            strengths: [FinancialHealthIndicatorEnum.savingsRate, FinancialHealthIndicatorEnum.goalProgress],
            improvements: [FinancialHealthIndicatorEnum.creditUtilization],
          ),
        ),
      ));

      // Assert
      expect(find.text("Você tem conseguido guardar parte da sua receita."), findsOneWidget);
      expect(find.text("Seus objetivos estão avançando."), findsOneWidget);
      expect(find.text("O uso do limite dos cartões está alto."), findsOneWidget);
      expect(find.text("Os destaques aparecem conforme seus indicadores evoluem."), findsNothing);
      expect(find.text("Nenhum ponto de atenção no momento."), findsNothing);
      // Header icon of each card plus one icon per item.
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsNWidgets(3));
      expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(2));
    } );
  } );
}
