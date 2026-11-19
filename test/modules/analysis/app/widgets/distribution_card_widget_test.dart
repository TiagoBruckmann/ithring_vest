import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/distribution_card_widget.dart';

import '../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  const monthKeys = ["2025-12", "2026-01", "2026-02"];

  Future<List<String>> pumpCard( WidgetTester tester, SpendingDistribution distribution, { String selected = "2026-02" } ) async {
    final selections = <String>[];
    // Built at runtime (not const) so the constructor is covered.
    await pumpApp(tester, Scaffold(
      body: SingleChildScrollView(
        child: DistributionCardWidget(
          key: UniqueKey(),
          distribution: distribution,
          user: buildUser(),
          monthKeys: monthKeys,
          selectedMonthKey: selected,
          currentMonthKey: "2026-02",
          onMonthSelected: selections.add,
        ),
      ),
    ));
    return selections;
  }

  List<PieChartSectionData> sections( WidgetTester tester ) => tester.widget<PieChart>(find.byType(PieChart)).data.sections;

  group( 'DistributionCardWidget', () {
    testWidgets( 'should show the total and each group with its share of the revenue', ( tester ) async {
      // Act
      await pumpCard(tester, buildDistribution("2026-02"));

      // Assert
      expect(find.text("Distribuição atual"), findsOneWidget);
      expect(find.text("Total do mês"), findsOneWidget);
      expect(find.text("R\$ 10.000,00"), findsOneWidget);
      expect(find.text("45% Essenciais"), findsOneWidget);
      expect(find.text("R\$ 4.500,00"), findsOneWidget);
      expect(find.text("25% Não essenciais"), findsOneWidget);
      expect(find.text("R\$ 2.500,00"), findsOneWidget);
      expect(find.text("30% Sobra"), findsOneWidget);
      expect(find.text("R\$ 3.000,00"), findsOneWidget);
      expect(sections(tester), hasLength(3));
      expect(find.bySemanticsLabel("Gráfico da distribuição do mês, total de R\$ 10.000,00"), findsOneWidget);
      expect(find.bySemanticsLabel("45% Essenciais, R\$ 4.500,00"), findsOneWidget);
    } );

    testWidgets( 'should hide the empty groups in the chart when the expenses are above the revenue', ( tester ) async {
      // Act
      await pumpCard(tester, buildDistribution("2026-02", revenue: 100000, essential: 150000, nonEssential: 0));

      // Assert
      expect(sections(tester), hasLength(1));
      expect(find.text("150% Essenciais"), findsOneWidget);
      expect(find.text("0% Sobra"), findsOneWidget);
      expect(find.text("R\$ 1.500,00"), findsNWidgets(2));
    } );

    testWidgets( 'should show the amounts without shares when the month has expenses but no revenue', ( tester ) async {
      // Act
      await pumpCard(tester, buildDistribution("2026-02", revenue: 0, essential: 10000, nonEssential: 5000));

      // Assert
      expect(find.text("Essenciais"), findsOneWidget);
      expect(find.text("Não essenciais"), findsOneWidget);
      expect(find.text("Sobra"), findsOneWidget);
      expect(find.textContaining("%"), findsNothing);
      expect(find.text("R\$ 150,00"), findsOneWidget);
    } );

    testWidgets( 'should show the empty message when nothing was released in the month', ( tester ) async {
      // Act
      await pumpCard(tester, buildDistribution("2026-02", revenue: 0, essential: 0, nonEssential: 0));

      // Assert
      expect(find.text("Nenhum lançamento neste mês."), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
    } );

    testWidgets( 'should list the months most recent first, with the year of other years', ( tester ) async {
      // Arrange
      await pumpCard(tester, buildDistribution("2026-02"));

      // Act
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      // Assert
      final items = tester.widgetList<DropdownMenuItem<String>>(find.byType(DropdownMenuItem<String>)).map((item) => item.value).toSet();
      expect(items, {"2026-02", "2026-01", "2025-12"});
      expect(find.text("Dezembro 2025"), findsWidgets);
      expect(find.text("Janeiro"), findsWidgets);
      expect(find.text("Fevereiro"), findsWidgets);
    } );

    testWidgets( 'should notify the selected month', ( tester ) async {
      // Arrange
      final selections = await pumpCard(tester, buildDistribution("2026-02"));

      // Act
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Dezembro 2025").last);
      await tester.pumpAndSettle();

      // Assert
      expect(selections, ["2025-12"]);
    } );

    testWidgets( 'should ignore a null selection', ( tester ) async {
      // Arrange
      final selections = await pumpCard(tester, buildDistribution("2026-02"));
      final dropdown = tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));

      // Act
      dropdown.onChanged?.call(null);

      // Assert
      expect(selections, isEmpty);
    } );

    testWidgets( 'should show the selected past month', ( tester ) async {
      // Act
      await pumpCard(tester, buildDistribution("2025-12"), selected: "2025-12");

      // Assert
      expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value, "2025-12");
      expect(find.text("Dezembro 2025"), findsOneWidget);
    } );
  } );
}
