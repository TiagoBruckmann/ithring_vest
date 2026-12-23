import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/exchange_rate_note_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  MonthlySummaryEntity summary({ bool withRates = true, bool isPartial = false }) {
    return MonthlySummaryEntity(
      monthKey: "2026-01",
      revenue: 100000,
      essentialSpent: 0,
      nonEssentialSpent: 0,
      coinAcronym: "BRL",
      exchangeRates: [
        if ( withRates ) buildRate("USD", "BRL", "5.389", quotedAt: DateTime.utc(2026, 1, 30)),
        if ( withRates ) buildRate("EUR", "BRL", "6.2", quotedAt: DateTime.utc(2026, 1, 30)),
      ],
      isPartial: isPartial,
    );
  }

  Future<void> pumpNote( WidgetTester tester, MonthlySummaryEntity summary, { bool isCurrentMonth = false } ) {
    // Built at runtime (not const) so the constructor is covered.
    return pumpApp(tester, Scaffold(
      body: ExchangeRateNoteWidget(key: UniqueKey(), summary: summary, user: buildUser(), isCurrentMonth: isCurrentMonth),
    ));
  }

  group( 'ExchangeRateNoteWidget', () {
    testWidgets( 'should show nothing when the month has only the user currency', ( tester ) async {
      // Act
      await pumpNote(tester, summary(withRates: false));

      // Assert
      expect(find.byType(Text), findsNothing);
    } );

    testWidgets( 'should show the current rates in the current month', ( tester ) async {
      // Act
      await pumpNote(tester, summary(), isCurrentMonth: true);

      // Assert
      expect(find.text("Cotação atual: 1 USD = R\$ 5,39 · 1 EUR = R\$ 6,20"), findsOneWidget);
      expect(find.text("Valores em moedas sem cotação não foram incluídos"), findsNothing);
    } );

    testWidgets( 'should show the closing rates and their date in a past month', ( tester ) async {
      // Act
      await pumpNote(tester, summary());

      // Assert
      expect(find.text("Cotação de fechamento (30/01): 1 USD = R\$ 5,39 · 1 EUR = R\$ 6,20"), findsOneWidget);
    } );

    testWidgets( 'should only tell that some values were left out when no rate was used', ( tester ) async {
      // Act
      await pumpNote(tester, summary(withRates: false, isPartial: true));

      // Assert
      expect(find.text("Valores em moedas sem cotação não foram incluídos"), findsOneWidget);
      expect(find.textContaining("Cotação"), findsNothing);
    } );

    testWidgets( 'should show the rates used and that some values were left out', ( tester ) async {
      // Act
      await pumpNote(tester, summary(isPartial: true), isCurrentMonth: true);

      // Assert
      expect(find.textContaining("Cotação atual"), findsOneWidget);
      expect(find.text("Valores em moedas sem cotação não foram incluídos"), findsOneWidget);
    } );
  } );
}
