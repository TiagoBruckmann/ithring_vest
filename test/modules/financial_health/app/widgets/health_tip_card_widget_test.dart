import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_tip_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'HealthTipCardWidget', () {
    testWidgets( 'should show the most relevant recommendation and open all of them', ( tester ) async {
      // Arrange
      var opened = 0;
      await pumpApp(tester, Scaffold(
        body: HealthTipCardWidget(
          key: UniqueKey(),
          recommendations: const ["build_reserve", "review_expenses"],
          onSeeAll: () => opened++,
        ),
      ));

      // Act
      await tester.tap(find.widgetWithText(OutlinedButton, "Ver dicas"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Dica do IthringVest"), findsOneWidget);
      expect(find.text("Comece a construir sua reserva de emergência."), findsOneWidget);
      expect(find.text("Revise suas despesas e identifique oportunidades de economia."), findsNothing);
      expect(opened, 1);
    } );

    testWidgets( 'should show the general tip and no button without recommendations', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(body: HealthTipCardWidget(recommendations: const [], onSeeAll: () {})));

      // Assert
      expect(find.text("Continue registrando seus lançamentos: quanto mais dados, mais precisa fica a sua avaliação."), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
    } );
  } );
}
