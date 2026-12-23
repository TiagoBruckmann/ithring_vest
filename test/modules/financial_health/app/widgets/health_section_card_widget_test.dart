import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  BoxDecoration decoration( WidgetTester tester ) {
    final container = tester.widget<Container>(find.descendant(of: find.byType(HealthSectionCardWidget), matching: find.byType(Container)).first);
    return container.decoration! as BoxDecoration;
  }

  group( 'HealthSectionCardWidget', () {
    testWidgets( 'should show the title, subtitle, leading, trailing and content', ( tester ) async {
      // Act
      await pumpApp(tester, Scaffold(
        body: HealthSectionCardWidget(
          key: UniqueKey(),
          title: "pages.financial_health.progress.title",
          subtitle: "pages.financial_health.progress.subtitle",
          leading: const Icon(Icons.bar_chart_rounded),
          trailing: const Text("trailing"),
          borderColor: Colors.red,
          backgroundColor: Colors.blue,
          child: const Text("content"),
        ),
      ));

      // Assert
      expect(find.text("Seu progresso"), findsOneWidget);
      expect(find.text("Evolução da sua pontuação"), findsOneWidget);
      expect(find.byIcon(Icons.bar_chart_rounded), findsOneWidget);
      expect(find.text("trailing"), findsOneWidget);
      expect(find.text("content"), findsOneWidget);
      expect(decoration(tester).color, Colors.blue);
      expect(( decoration(tester).border! as Border ).top.color, Colors.red);
    } );

    testWidgets( 'should show only the content with the default colors without a title', ( tester ) async {
      // Act
      await pumpApp(tester, const Scaffold(body: HealthSectionCardWidget(child: Text("content"))));

      // Assert
      final context = tester.element(find.byType(HealthSectionCardWidget));
      expect(find.text("content"), findsOneWidget);
      expect(find.byType(Row), findsNothing);
      expect(decoration(tester).color, Theme.of(context).cardColor);
      expect(( decoration(tester).border! as Border ).top.color, AppSemanticColors.of(context).subtleBorder);
    } );

    testWidgets( 'should show the title without subtitle, leading nor trailing', ( tester ) async {
      // Act
      await pumpApp(tester, const Scaffold(body: HealthSectionCardWidget(title: "pages.financial_health.tip.title", child: Text("content"))));

      // Assert
      expect(find.text("Dica do IthringVest"), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    } );
  } );
}
