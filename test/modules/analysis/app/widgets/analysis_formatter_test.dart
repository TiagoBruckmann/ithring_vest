import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  /// Pumps the app and returns a context with the pt-BR translations loaded.
  Future<BuildContext> translatedContext( WidgetTester tester ) async {
    await pumpApp(tester, const Scaffold(body: SizedBox(key: ValueKey("anchor"))));
    return tester.element(find.byKey(const ValueKey("anchor")));
  }

  group( 'AnalysisFormatter.money', () {
    test( 'should format with the currency of the user', () {
      // Assert
      expect(AnalysisFormatter.money(1000050, buildUser()), "R\$ 10.000,50");
      expect(AnalysisFormatter.money(0, buildUser()), "R\$ 0,00");
    } );

    test( 'should use the separators and decimal places of a user in another currency', () {
      // Arrange
      final user = UserEntity(
        id: "uid",
        photoUrl: "",
        name: "Murtagh",
        email: "murtagh@example.com",
        coinAcronym: "USD",
        coinSymbol: "\$",
        thousandSeparator: ",",
        decimalSeparator: ".",
        decimalPlaces: 2,
        createdAt: DateTime.utc(2024, 5, 10),
        stepMissing: "",
        financialBalance: UserFinancialBalanceEntity.default503020(),
        settings: UserSettingsEntity.defaultSettings(),
        oldBalance: 0,
        isRegisterFinished: true,
      );

      // Assert
      expect(AnalysisFormatter.money(1000050, user), "\$ 10,000.50");
    } );
  } );

  group( 'AnalysisFormatter.percentage', () {
    test( 'should show the x100 scale without decimals', () {
      // Assert
      expect(AnalysisFormatter.percentage(5000), "50%");
      expect(AnalysisFormatter.percentage(0), "0%");
      expect(AnalysisFormatter.percentage(15000), "150%");
    } );
  } );

  group( 'AnalysisFormatter.monthName', () {
    testWidgets( 'should show only the month name in the current year', ( tester ) async {
      // Arrange
      final context = await translatedContext(tester);

      // Assert
      expect(AnalysisFormatter.monthName(context, "2026-05", currentMonthKey: "2026-11"), "Maio");
      expect(AnalysisFormatter.monthName(context, "2026-11", currentMonthKey: "2026-11"), "Novembro");
    } );

    testWidgets( 'should add the year for a month of another year', ( tester ) async {
      // Arrange
      final context = await translatedContext(tester);

      // Assert
      expect(AnalysisFormatter.monthName(context, "2025-12", currentMonthKey: "2026-02"), "Dezembro 2025");
    } );
  } );

  group( 'AnalysisFormatter.shortMonthName', () {
    testWidgets( 'should keep the first 3 letters of the month', ( tester ) async {
      // Arrange
      final context = await translatedContext(tester);

      // Assert
      expect(AnalysisFormatter.shortMonthName(context, "2026-05"), "Mai");
      expect(AnalysisFormatter.shortMonthName(context, "2026-09"), "Set");
    } );

    testWidgets( 'should keep a month name with up to 3 letters as is', ( tester ) async {
      // Arrange
      await pumpApp(tester, const Scaffold(body: SizedBox(key: ValueKey("anchor"))), locale: const Locale("en", "US"));
      final context = tester.element(find.byKey(const ValueKey("anchor")));

      // Assert
      expect(AnalysisFormatter.shortMonthName(context, "2026-05"), "May");
    } );
  } );
}
