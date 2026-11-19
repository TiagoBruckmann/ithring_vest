@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/exchange_rate_note_widget.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/quote_helpers.dart';
import '../../../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'ExchangeRateNoteWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      final summary = MonthlySummaryEntity(
        monthKey: "2026-01",
        revenue: 100000,
        essentialSpent: 0,
        nonEssentialSpent: 0,
        coinAcronym: "BRL",
        exchangeRates: [buildRate("USD", "BRL", "5.389", quotedAt: DateTime.utc(2026, 1, 30))],
        isPartial: true,
      );
      await pumpApp(
        tester,
        goldenFrame(ExchangeRateNoteWidget(summary: summary, user: buildUser(), isCurrentMonth: false)),
        themeMode: entry.value,
      );

      // Assert
      await expectLater(find.byKey(goldenKey), matchesGoldenFile('goldens/exchange_rate_note_widget_${entry.key}.png'));
    } );
  }
}
