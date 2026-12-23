@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/quote_status_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'QuoteStatusWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp(
        tester,
        goldenFrame(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              // Local time, so the golden does not depend on the time zone.
              QuoteStatusWidget(updatedAt: DateTime(2026, 11, 19, 9, 5), hasFailed: false),
              const QuoteStatusWidget(updatedAt: null, hasFailed: true),
            ],
          ),
        ),
        themeMode: entry.value,
      );

      // Assert
      await expectLater(find.byKey(goldenKey), matchesGoldenFile('goldens/quote_status_widget_${entry.key}.png'));
    } );
  }
}
