import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  PillarResultEntity pillarOf( FinancialHealthPillarEnum pillar ) {
    return buildFullEvaluation().pillars.firstWhere(( item ) => item.pillar == pillar);
  }

  /// Opens the sheet of [pillar] from a button, as the financial health page does.
  Future<void> openSheet( WidgetTester tester, PillarResultEntity pillar, { VoidCallback? onManageGoals } ) async {
    await pumpApp(tester, Scaffold(
      body: Builder(
        builder: ( context ) => TextButton(
          onPressed: () => PillarDetailSheet.show(context, pillar: pillar, onManageGoals: onManageGoals ?? () {}),
          child: const Text("open"),
        ),
      ),
    ));
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
  }

  group( 'PillarDetailSheet', () {
    testWidgets( 'should show the weight, the score, the value and the description of each indicator', ( tester ) async {
      // Act
      await openSheet(tester, pillarOf(FinancialHealthPillarEnum.security));

      // Assert
      expect(find.byType(PillarDetailSheet), findsOneWidget);
      expect(find.text("Segurança Financeira"), findsOneWidget);
      expect(find.text("Peso na pontuação geral: 25%"), findsOneWidget);
      expect(find.text("Reserva de emergência"), findsOneWidget);
      expect(find.text("90 / 100"), findsOneWidget);
      expect(find.text("Resultado: 90%"), findsOneWidget);
      expect(find.text("Cobertura da reserva"), findsOneWidget);
      expect(find.text("Resultado: 2,5 meses"), findsOneWidget);
      expect(find.text("Quantos meses de gastos essenciais a sua reserva cobriria."), findsOneWidget);
      // Indicator without data: status instead of the score, and no bar.
      expect(find.text("Estabilidade da renda"), findsOneWidget);
      expect(find.text("Dados insuficientes"), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(find.text("Gerenciar objetivos"), findsNothing);
    } );

    testWidgets( 'should show the number of classes and flag the indicator with values left out', ( tester ) async {
      // Act
      await openSheet(tester, pillarOf(FinancialHealthPillarEnum.wealth));

      // Assert
      expect(find.text("Peso na pontuação geral: 20%"), findsOneWidget);
      expect(find.text("Resultado: 1 classes"), findsOneWidget);
      expect(find.text("Resultado: 0%"), findsOneWidget);
      expect(find.text("Valores em moedas sem cotação não foram incluídos."), findsOneWidget);
    } );

    testWidgets( 'should show the status of a not applicable indicator', ( tester ) async {
      // Act
      await openSheet(tester, pillarOf(FinancialHealthPillarEnum.credit));

      // Assert
      expect(find.text("Utilização do limite de crédito"), findsOneWidget);
      expect(find.text("Não se aplica"), findsOneWidget);
      expect(find.textContaining("Resultado:"), findsNothing);
    } );

    testWidgets( 'should offer the goals in the planning pillar and close before opening them', ( tester ) async {
      // Arrange
      var opened = 0;
      await openSheet(tester, pillarOf(FinancialHealthPillarEnum.planning), onManageGoals: () => opened++);
      // The planning criteria has no value to show: only the goal progress has a result.
      expect(find.text("Resultado: 25%"), findsOneWidget);
      expect(find.textContaining("Resultado:"), findsOneWidget);

      // Act
      await tester.tap(find.text("Gerenciar objetivos"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PillarDetailSheet), findsNothing);
      expect(opened, 1);
    } );

    testWidgets( 'should build directly with a key', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: PillarDetailSheet(key: UniqueKey(), pillar: pillarOf(FinancialHealthPillarEnum.control), onManageGoals: () {})));

      // Assert
      expect(find.text("Controle Financeiro"), findsOneWidget);
      expect(find.text("Resultado: 75%"), findsOneWidget);
    } );
  } );
}
