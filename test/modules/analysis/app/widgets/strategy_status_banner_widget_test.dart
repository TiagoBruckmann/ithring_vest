import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_status_banner_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpBanner( WidgetTester tester, StrategyStatus status ) {
    // Built at runtime (not const) so the constructor is covered.
    return pumpApp(tester, Scaffold(body: StrategyStatusBannerWidget(key: UniqueKey(), status: status)));
  }

  Color iconColor( WidgetTester tester ) => tester.widget<Icon>(find.byType(Icon)).color ?? Colors.transparent;

  ColorScheme scheme( WidgetTester tester ) => Theme.of(tester.element(find.byType(StrategyStatusBannerWidget))).colorScheme;

  group( 'StrategyStatusBannerWidget', () {
    testWidgets( 'should ask for the revenues when the month has no revenue', ( tester ) async {
      // Act
      await pumpBanner(tester, const StrategyNoRevenue());

      // Assert
      expect(find.text("Sem receita neste mês"), findsOneWidget);
      expect(find.text("Lance suas receitas para comparar seus gastos com a sua estratégia."), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(iconColor(tester), scheme(tester).onSurface);
    } );

    testWidgets( 'should show the essential difference with a constructive message', ( tester ) async {
      // Act
      await pumpBanner(tester, const StrategyOverEssential(1200));

      // Assert
      expect(find.text("Atenção aos gastos essenciais"), findsOneWidget);
      expect(find.text("Seus gastos essenciais estão 12% acima da sua estratégia. Que tal revisar algumas contas fixas?"), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      // A warning, never the error color (the communication is never judgmental).
      expect(iconColor(tester), scheme(tester).onTertiary);
      expect(iconColor(tester), isNot(scheme(tester).error));
    } );

    testWidgets( 'should show the non-essential difference', ( tester ) async {
      // Act
      await pumpBanner(tester, const StrategyOverNonEssential(500));

      // Assert
      expect(find.text("Atenção aos gastos não essenciais"), findsOneWidget);
      expect(find.text("Seus gastos não essenciais estão 5% acima da sua estratégia. Pequenos ajustes já fazem diferença."), findsOneWidget);
      expect(iconColor(tester), scheme(tester).onTertiary);
    } );

    testWidgets( 'should show the essential margin when the month is within the strategy', ( tester ) async {
      // Act
      await pumpBanner(tester, const StrategyWithin(500));

      // Assert
      expect(find.text("Dentro da sua estratégia! ✅"), findsOneWidget);
      expect(find.text("Você está 5% abaixo do limite de gastos essenciais."), findsOneWidget);
      expect(find.byIcon(Icons.track_changes), findsOneWidget);
      expect(iconColor(tester), Theme.of(tester.element(find.byType(StrategyStatusBannerWidget))).primaryColor);
    } );

    testWidgets( 'should show a zero margin when exactly at the strategy', ( tester ) async {
      // Act
      await pumpBanner(tester, const StrategyWithin(0));

      // Assert
      expect(find.text("Você está 0% abaixo do limite de gastos essenciais."), findsOneWidget);
    } );
  } );
}
