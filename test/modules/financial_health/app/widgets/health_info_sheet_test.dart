import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_info_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'HealthInfoSheet', () {
    testWidgets( 'should explain the pillars with their weights, the levels and the matrix version', ( tester ) async {
      // Arrange
      await pumpApp(tester, Scaffold(
        body: Builder(
          builder: ( context ) => TextButton(
            onPressed: () => HealthInfoSheet.show(context),
            child: const Text("open"),
          ),
        ),
      ));

      // Act
      await tester.tap(find.text("open"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Como calculamos"), findsOneWidget);
      expect(find.text("A pontuação vai de 0 a 100 e combina cinco pilares, cada um com seu peso:"), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(5));
      expect(find.widgetWithText(ListTile, "Segurança Financeira"), findsOneWidget);
      expect(find.text("25%"), findsNWidgets(2));
      expect(find.text("20%"), findsNWidgets(2));
      expect(find.text("10%"), findsOneWidget);
      expect(find.text("Faixas: 0–49 Ruim, 50–69 Mediano, 70–89 Bom e 90–100 Muito bom."), findsOneWidget);
      await tester.scrollUntilVisible(find.text("Versão da matriz: 1"), 100, scrollable: find.byType(Scrollable).last);
      expect(find.text("Versão da matriz: 1"), findsOneWidget);
    } );

    testWidgets( 'should build directly with a key', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthInfoSheet(key: UniqueKey())));

      // Assert
      expect(find.byType(HealthInfoSheet), findsOneWidget);
    } );
  } );
}
