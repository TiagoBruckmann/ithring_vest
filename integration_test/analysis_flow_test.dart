import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/modules/analysis/app/analysis_page.dart';
import 'package:ithring_vest/modules/analysis/app/financial_strategy_page.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  /// The harness uses the real clock: the past months are relative to the current month.
  final now = const AppClock().now();
  String pastMonthKey( int monthsAgo ) => ReleaseEntity.monthKeyOf(DateTime(now.year, now.month - monthsAgo));

  MonthlySummaryEntity pastMonth( int monthsAgo, { required int essential } ) {
    return MonthlySummaryEntity(
      monthKey: pastMonthKey(monthsAgo),
      revenue: 1000000,
      essentialSpent: essential,
      nonEssentialSpent: 200000,
      coinAcronym: brl.acronym,
    );
  }

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app
      ..signIn(buildUser())
      ..accounts = [buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true)]
      ..pastMonths = [for ( int i = 5; i > 0; i-- ) pastMonth(i, essential: ( i == 1 ) ? 620000 : 400000)];
    // Current month: revenue R$ 5.000,00 and essential R$ 2.000,00 (40%, within the 50/30/20 strategy).
    when(app.categoryUseCase.getUserCategories).thenAnswer((_) async => right(userCategories(spentEssential: 200000)));
  } );

  tearDown( () => app.dispose() );

  Future<void> openAnalysis( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    expect(find.byType(DashboardPage), findsOneWidget);
    await tapVisible(tester, find.text(tr("shared.bottom_bar.analysis")));
  }

  group( 'Analysis flow', () {
    testWidgets( 'should open the analysis from the bottom bar and show the distribution of the current month', ( tester ) async {
      // Act
      await openAnalysis(tester);

      // Assert
      expect(find.byType(AnalysisPage), findsOneWidget);
      expect(find.text(tr("pages.analysis.distribution.title")), findsOneWidget);
      expect(find.text(formatCoin(500000)), findsOneWidget);
      expect(find.text("40% ${tr("pages.analysis.groups.essential")}"), findsOneWidget);
      expect(find.text("60% ${tr("pages.analysis.groups.leftover")}"), findsOneWidget);
      expect(find.text(tr("pages.analysis.status.within.title")), findsOneWidget);
      verify(() => app.analysisUseCase.getPastMonths(coinAcronym: brl.acronym)).called(1);
      // The categories were already loaded by the dashboard (same month): not read again.
      verify(app.categoryUseCase.getUserCategories).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the distribution of a past month when it is selected', ( tester ) async {
      // Arrange
      await openAnalysis(tester);
      final lastMonth = pastMonthKey(1);

      // Act
      await tapVisible(tester, find.byType(DropdownButton<String>));
      await tapVisible(tester, find.byWidgetPredicate((widget) => widget is DropdownMenuItem<String> && widget.value == lastMonth).last);

      // Assert
      expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value, lastMonth);
      expect(find.text(formatCoin(1000000)), findsOneWidget);
      expect(find.text("62% ${tr("pages.analysis.groups.essential")}"), findsOneWidget);
      expect(find.text(tr("pages.analysis.status.over_essential.title")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the error and load again on retry when the past months fail', ( tester ) async {
      // Arrange
      when(() => app.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym")))
        .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openAnalysis(tester);
      expect(find.text(tr("pages.analysis.load_error")), findsOneWidget);
      when(() => app.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(app.pastMonths));

      // Act
      await tapVisible(tester, find.text(tr("pages.analysis.retry")));

      // Assert
      expect(find.text(tr("pages.analysis.load_error")), findsNothing);
      expect(find.text(tr("pages.analysis.distribution.title")), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the analysis without the investments when they fail and load them on retry', ( tester ) async {
      // Arrange
      when(app.analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openAnalysis(tester);
      expect(find.text(tr("pages.analysis.investments_missing")), findsOneWidget);
      expect(find.text("60% ${tr("pages.analysis.groups.leftover_and_investments")}"), findsOneWidget);
      when(app.analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => right(<ReleaseEntity>[]));

      // Act
      await tapVisible(tester, find.text(tr("pages.analysis.retry")));

      // Assert
      expect(find.text(tr("pages.analysis.investments_missing")), findsNothing);
      expect(find.text("60% ${tr("pages.analysis.groups.leftover")}"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should edit the strategy and show it back in the analysis', ( tester ) async {
      // Arrange
      when(() => app.userUseCase.updateFinancialBalance(any(), any())).thenAnswer((invocation) async {
        final user = invocation.positionalArguments.first as UserEntity;
        return right(user.copyWith(financialBalance: invocation.positionalArguments.last as UserFinancialBalanceEntity));
      });
      await openAnalysis(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.analysis.strategy.edit")));
      expect(find.byType(FinancialStrategyPage), findsOneWidget);
      tester.widget<Slider>(find.byType(Slider).at(0)).onChanged?.call(60);
      await tester.pumpAndSettle();
      tester.widget<Slider>(find.byType(Slider).at(1)).onChanged?.call(20);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(tr("pages.financial_strategy.save")));

      // Assert
      final balance = verify(() => app.userUseCase.updateFinancialBalance(any(), captureAny())).captured.single as UserFinancialBalanceEntity;
      expect([balance.essentialExpenses, balance.nonEssentialExpenses, balance.investments], [60, 20, 20]);
      expect(find.byType(AnalysisPage), findsOneWidget);
      await tester.ensureVisible(find.text(tr("pages.analysis.strategy.title")));
      await tester.pumpAndSettle();
      expect(find.text("60%"), findsWidgets);

      await finishFlow(tester);
    } );
  } );
}
