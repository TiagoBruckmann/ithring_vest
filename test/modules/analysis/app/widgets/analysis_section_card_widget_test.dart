import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group( 'AnalysisSectionCardWidget', () {
    testWidgets( 'should show the translated title as a header and the content', ( tester ) async {
      // Act
      // Built at runtime (not const) so the constructor is covered.
      await pumpApp(tester, Scaffold(
        body: AnalysisSectionCardWidget(key: UniqueKey(), title: "pages.analysis.strategy.title", child: const Text("content")),
      ));

      // Assert
      expect(find.text("Sua estratégia atual"), findsOneWidget);
      expect(find.text("content"), findsOneWidget);
      expect(find.bySemanticsLabel("Sua estratégia atual"), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    } );

    testWidgets( 'should show the trailing action', ( tester ) async {
      // Arrange
      var taps = 0;
      await pumpApp(tester, Scaffold(
        body: AnalysisSectionCardWidget(
          title: "pages.analysis.evolution.title",
          trailing: TextButton(onPressed: () => taps++, child: const Text("action")),
          child: const SizedBox.shrink(),
        ),
      ));

      // Act
      await tester.tap(find.text("action"));

      // Assert
      expect(find.text("Evolução mensal"), findsOneWidget);
      expect(taps, 1);
    } );
  } );
}
