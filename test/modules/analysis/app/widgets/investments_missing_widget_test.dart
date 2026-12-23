import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/investments_missing_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'InvestmentsMissingWidget', () {
    testWidgets( 'should explain what is missing and try again on tap', ( tester ) async {
      // Arrange
      var retries = 0;
      await pumpApp(tester, Scaffold(body: InvestmentsMissingWidget(onRetry: () => retries++)));

      // Act
      await tester.tap(find.text("Tentar novamente"));

      // Assert
      expect(find.text("Não foi possível carregar os investimentos deste mês. Os outros dados estão atualizados."), findsOneWidget);
      expect(retries, 1);
    } );

    testWidgets( 'should fit a small screen with an enlarged font', ( tester ) async {
      // Act
      await pumpApp(
        tester,
        Scaffold(body: SingleChildScrollView(child: InvestmentsMissingWidget(onRetry: () {}))),
        textScale: 2,
        screenSize: const Size( 320, 640 ),
      );

      // Assert
      expect(tester.takeException(), isNull);
    } );
  } );
}
