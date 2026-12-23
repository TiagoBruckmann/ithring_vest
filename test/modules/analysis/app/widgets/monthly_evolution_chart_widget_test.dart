import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/monthly_evolution_chart_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpChart( WidgetTester tester, List<SpendingDistribution> months ) {
    // Built at runtime (not const) so the constructor is covered.
    return pumpApp(tester, Scaffold(
      body: SingleChildScrollView(child: MonthlyEvolutionChartWidget(key: UniqueKey(), months: months)),
    ));
  }

  LineChartData chartData( WidgetTester tester ) => tester.widget<LineChart>(find.byType(LineChart)).data;

  group( 'MonthlyEvolutionChartWidget', () {
    testWidgets( 'should draw one line per group with the share of the revenue of each month', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-09", essential: 500000),
        buildDistribution("2026-10", nonEssential: 300000),
      ]);

      // Assert
      final data = chartData(tester);
      expect(data.lineBarsData, hasLength(4));
      expect(data.lineBarsData[0].spots, const [FlSpot(0, 50), FlSpot(1, 45)]);
      expect(data.lineBarsData[1].spots, const [FlSpot(0, 25), FlSpot(1, 30)]);
      // Investments (none in these months) and the leftover.
      expect(data.lineBarsData[2].spots, const [FlSpot(0, 0), FlSpot(1, 0)]);
      expect(data.lineBarsData[3].spots, const [FlSpot(0, 25), FlSpot(1, 25)]);
      expect(data.maxX, 1);
      expect(data.maxY, 100);
      expect(find.text("Evolução mensal"), findsOneWidget);
      expect(find.text("Últimos 6 meses"), findsOneWidget);
      expect(find.text("Set"), findsOneWidget);
      expect(find.text("Out"), findsOneWidget);
      expect(find.text("100%"), findsOneWidget);
      expect(find.text("0%"), findsOneWidget);
      expect(find.text("Sobra"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp("Gráfico da evolução mensal")), findsOneWidget);
    } );

    testWidgets( 'should leave a gap in the months without revenue', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-08"),
        buildDistribution("2026-09", revenue: 0, essential: 100000),
        buildDistribution("2026-10"),
      ]);

      // Assert
      final spots = chartData(tester).lineBarsData.first.spots;
      expect(spots[0], const FlSpot(0, 45));
      expect(spots[1].isNull(), isTrue);
      expect(spots[2], const FlSpot(2, 45));
      expect(find.text("Set"), findsOneWidget);
    } );

    testWidgets( 'should leave a gap only in the investments and in the leftover when the investments were not loaded', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-09"),
        buildDistribution("2026-10", isInvestmentsMissing: true),
      ]);

      // Assert
      final gaps = chartData(tester).lineBarsData.map((line) => line.spots.last.isNull());
      expect(gaps, [false, false, true, true]);
    } );

    testWidgets( 'should grow the Y axis in steps of 25% when a group goes above the revenue', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-09", revenue: 100000, essential: 130100, nonEssential: 0),
        buildDistribution("2026-10"),
      ]);

      // Assert
      expect(chartData(tester).maxY, 150);
      expect(find.text("150%"), findsOneWidget);
    } );

    testWidgets( 'should keep the Y axis at exactly 125% when the highest share is 125%', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-10", revenue: 100000, essential: 0, nonEssential: 125000),
      ]);

      // Assert
      expect(chartData(tester).maxY, 125);
    } );

    testWidgets( 'should show the empty message when no month has revenue', ( tester ) async {
      // Act
      await pumpChart(tester, [
        buildDistribution("2026-09", revenue: 0, essential: 100000),
        buildDistribution("2026-10", revenue: 0, essential: 0, nonEssential: 0),
      ]);

      // Assert
      expect(find.byType(LineChart), findsNothing);
      expect(find.text("Ainda não há receitas lançadas nos últimos meses."), findsOneWidget);
    } );
  } );
}
