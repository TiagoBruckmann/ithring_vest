import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/categories/app/widgets/financial_balance_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  group( 'FinancialBalanceCardWidget', () {
    testWidgets( 'should show the default 50/30/20 split', ( tester ) async {
      // Arrange / Act
      await pumpApp(tester, Scaffold(body: FinancialBalanceCardWidget(financialBalance: UserFinancialBalanceEntity.default503020(), onTap: () {})));

      // Assert
      expect(find.text("Saúde Financeira"), findsOneWidget);
      expect(find.text("Acompanhe sua distribuição 50/30/20 e mantenha o equilíbrio."), findsOneWidget);
    } );

    testWidgets( 'should keep the decimals only when the share has them', ( tester ) async {
      // Arrange / Act
      await pumpApp(tester, Scaffold(body: FinancialBalanceCardWidget(financialBalance: const UserFinancialBalanceEntity(55.0, 24.5, 20), onTap: () {})));

      // Assert
      expect(find.text("Acompanhe sua distribuição 55/24.5/20 e mantenha o equilíbrio."), findsOneWidget);
    } );

    testWidgets( 'should call onTap when tapped', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp(tester, Scaffold(body: FinancialBalanceCardWidget(financialBalance: UserFinancialBalanceEntity.default503020(), onTap: () => taps++)));

      // Act
      await tester.tap(find.byType(FinancialBalanceCardWidget));
      await tester.pump();

      // Assert
      expect(taps, 1);
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'FinancialBalanceCardWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(FinancialBalanceCardWidget(financialBalance: UserFinancialBalanceEntity.default503020(), onTap: () {})),
        themeMode: mode,
      );

      await expectGolden(tester, "financial_balance_card_widget", mode, finder: find.byKey(goldenBoxKey));
    }, tags: ['golden'] );
  }
}
