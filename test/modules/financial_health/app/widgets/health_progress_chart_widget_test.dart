import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_progress_chart_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  const emptyText = "Seu histórico começa agora. A evolução aparece a partir do segundo mês avaliado.";

  group( 'HealthProgressChartWidget', () {
    testWidgets( 'should explain that the history is starting without records', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthProgressChartWidget(key: UniqueKey(), records: const [])));

      // Assert
      expect(find.text("Seu progresso"), findsOneWidget);
      expect(find.text("Últimos 6 meses"), findsOneWidget);
      expect(find.text(emptyText), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
    } );

    testWidgets( 'should keep the empty message with fewer than two scored months', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthProgressChartWidget(records: [
        buildHealthRecord("2026-10", evaluation: buildEvaluation(score: null)),
        buildHealthRecord("2026-11", evaluation: buildEvaluation(score: 70)),
      ])));

      // Assert
      expect(find.text(emptyText), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
    } );

    testWidgets( 'should draw the line with a gap for the month without score', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthProgressChartWidget(records: [
        buildHealthRecord("2026-09", evaluation: buildEvaluation(score: 40)),
        buildHealthRecord("2026-10", evaluation: buildEvaluation(score: null)),
        buildHealthRecord("2026-11", evaluation: buildEvaluation(score: 72)),
      ])));

      // Assert
      final chart = tester.widget<LineChart>(find.byType(LineChart));
      final spots = chart.data.lineBarsData.single.spots;
      expect(spots, hasLength(3));
      expect(spots.first, const FlSpot(0, 40));
      expect(spots[1], FlSpot.nullSpot);
      expect(spots.last, const FlSpot(2, 72));
      expect(chart.data.maxX, 2);
      expect(find.text(emptyText), findsNothing);
      expect(find.text("Set"), findsOneWidget);
      expect(find.text("Out"), findsOneWidget);
      expect(find.text("Nov"), findsOneWidget);
      expect(find.text("50"), findsOneWidget);
      expect(
        find.byWidgetPredicate(( widget ) => widget is Semantics && widget.properties.label == "Gráfico da evolução da pontuação, de 40 para 72"),
        findsOneWidget,
      );
    } );
  } );
}
