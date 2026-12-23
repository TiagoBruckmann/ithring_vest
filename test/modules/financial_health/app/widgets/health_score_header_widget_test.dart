import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_score_header_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  CircularProgressPainterWidget painter( WidgetTester tester ) {
    return tester.widget<CustomPaint>(
      find.byWidgetPredicate(( widget ) => widget is CustomPaint && widget.painter is CircularProgressPainterWidget),
    ).painter! as CircularProgressPainterWidget;
  }

  Finder semanticsWithLabel( String label ) {
    return find.byWidgetPredicate(( widget ) => widget is Semantics && widget.properties.label == label);
  }

  /// Vertical distance between the ring and the level title: positive when stacked.
  double ringToTitle( WidgetTester tester, String title ) {
    return tester.getTopLeft(find.text(title)).dy - tester.getBottomLeft(find.byType(CustomPaint).last).dy;
  }

  group( 'HealthScoreHeaderWidget', () {
    testWidgets( 'should show the score, the level and its message side by side on a wide screen', ( tester ) async {
      // Act
      await pumpApp(
        tester,
        Scaffold(body: HealthScoreHeaderWidget(key: UniqueKey(), evaluation: buildEvaluation(score: 92))),
        screenSize: const Size(600, 900),
      );

      // Assert
      final context = tester.element(find.byType(HealthScoreHeaderWidget));
      expect(find.text("92"), findsOneWidget);
      expect(find.text("/100"), findsOneWidget);
      expect(find.text("Muito bom"), findsOneWidget);
      expect(find.text("Excelente!"), findsOneWidget);
      expect(find.text("Continue assim para conquistar ainda mais liberdade financeira!"), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNothing);
      expect(painter(tester).progress, 0.92);
      expect(painter(tester).primaryColor, AppSemanticColors.of(context).healthGood);
      expect(semanticsWithLabel("Pontuação 92 de 100"), findsOneWidget);
      expect(ringToTitle(tester, "Excelente!"), lessThan(0));
    } );

    testWidgets( 'should stack the score over the message on a narrow screen', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthScoreHeaderWidget(evaluation: buildEvaluation(score: 40))));

      // Assert
      expect(find.text("Ruim"), findsOneWidget);
      expect(ringToTitle(tester, "Vamos reorganizar"), greaterThan(0));
    } );

    testWidgets( 'should stack the score over the message with a large font', ( tester ) async {
      // Act
      await pumpApp(
        tester,
        Scaffold(body: SingleChildScrollView(child: HealthScoreHeaderWidget(evaluation: buildEvaluation(score: 55)))),
        screenSize: const Size(600, 1400),
        textScale: 1.5,
      );

      // Assert
      expect(find.text("Mediano"), findsOneWidget);
      expect(ringToTitle(tester, "No caminho certo"), greaterThan(0));
    } );

    testWidgets( 'should flag an incomplete evaluation with the share of the data evaluated', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthScoreHeaderWidget(evaluation: buildEvaluation(score: 75, isComplete: false, dataConfidence: 65))));

      // Assert
      expect(find.text("Bom"), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.textContaining("65% dos dados puderam ser avaliados"), findsOneWidget);
    } );

    testWidgets( 'should show a dash and the pending level without a score', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthScoreHeaderWidget(evaluation: buildEvaluation(score: null, isComplete: false, dataConfidence: 0))));

      // Assert
      final context = tester.element(find.byType(HealthScoreHeaderWidget));
      expect(find.text("—"), findsOneWidget);
      expect(find.text("Em análise"), findsOneWidget);
      expect(find.text("Ainda não há dados suficientes"), findsOneWidget);
      expect(painter(tester).progress, 0);
      expect(painter(tester).primaryColor, Theme.of(context).colorScheme.onSurfaceVariant);
      expect(semanticsWithLabel("Sem pontuação"), findsOneWidget);
    } );
  } );
}
