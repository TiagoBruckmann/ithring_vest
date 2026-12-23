import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/quote_status_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  /// Local time on purpose: the widget shows the local hour, so the text does not depend on the
  /// time zone of the machine running the tests.
  final updatedAt = DateTime(2026, 11, 19, 9, 5);

  Future<void> pumpStatus( WidgetTester tester, { DateTime? date, bool hasFailed = false, TextStyle? style } ) {
    // Built at runtime (not const) so the constructor is covered.
    return pumpApp(tester, Scaffold(body: QuoteStatusWidget(key: UniqueKey(), updatedAt: date, hasFailed: hasFailed, style: style)));
  }

  group( 'QuoteStatusWidget', () {
    testWidgets( 'should show nothing when no quotation was needed nor failed', ( tester ) async {
      // Act
      await pumpStatus(tester);

      // Assert
      expect(find.byType(Text), findsNothing);
      expect(find.byType(Icon), findsNothing);
    } );

    testWidgets( 'should show the local hour of the quotation', ( tester ) async {
      // Act
      await pumpStatus(tester, date: updatedAt);

      // Assert
      expect(find.text("Cotação das 09:05"), findsOneWidget);
      expect(find.byIcon(Icons.currency_exchange_outlined), findsOneWidget);
    } );

    testWidgets( 'should convert a UTC quotation time to the local hour', ( tester ) async {
      // Arrange
      final utc = DateTime.utc(2026, 11, 19, 15, 30);
      final local = utc.toLocal();
      final expected = "${local.hour.toString().padLeft(2, "0")}:${local.minute.toString().padLeft(2, "0")}";

      // Act
      await pumpStatus(tester, date: utc);

      // Assert
      expect(find.text("Cotação das $expected"), findsOneWidget);
    } );

    testWidgets( 'should keep showing the last quotation hour after a failed refresh', ( tester ) async {
      // Act
      await pumpStatus(tester, date: updatedAt, hasFailed: true);

      // Assert
      expect(find.text("Cotação das 09:05"), findsOneWidget);
    } );

    testWidgets( 'should tell the quotation is unavailable when it failed without a previous one', ( tester ) async {
      // Act
      await pumpStatus(tester, hasFailed: true, style: const TextStyle(color: Colors.red));

      // Assert
      expect(find.text("Cotação indisponível: outras moedas aparecem separadas"), findsOneWidget);
      final icon = tester.widget<Icon>(find.byIcon(Icons.sync_problem_outlined));
      expect(icon.color, Colors.red);
    } );
  } );
}
