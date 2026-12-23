import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:ithring_vest/modules/analysis/app/analysis_page.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/distribution_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/investments_missing_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/monthly_evolution_chart_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_status_banner_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  /// November 2026 (current month of `releaseNow`): revenue R$ 10.000,00, essential R$ 4.500,00
  /// and non-essential R$ 2.000,00 (within the 50/30/20 strategy).
  List<CategoryEntity> currentCategories() {
    return [
      buildCategory(isRevenue: true, valueLimit: 1000000, valueSpent: 1000000),
      buildCategory(isEssentialExpense: true, valueSpent: 450000),
      buildCategory(valueSpent: 200000),
    ];
  }

  void stubCategories( List<CategoryEntity> categories ) {
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories));
  }

  void stubPastMonths( Either<Failure, List<MonthlySummaryEntity>> response ) {
    when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => response);
  }

  Future<void> pumpPage( WidgetTester tester ) async {
    // Built at runtime (not const) so the constructor is covered.
    await pumpApp(tester, AnalysisPage(key: UniqueKey()));
  }

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
    stubCategories(currentCategories());
    stubPastMonths(right(sampleAnalysisPastMonths()));
  } );

  tearDown( () async => env.tearDown() );

  group( 'AnalysisPage', () {
    testWidgets( 'should show the analysis of the current month with the past months in the chart', ( tester ) async {
      // Act
      await pumpPage(tester);

      // Assert
      expect(find.text("Saúde Financeira"), findsOneWidget);
      expect(find.byType(FinancialScoreWidget), findsOneWidget);
      expect(find.byType(DistributionCardWidget), findsOneWidget);
      expect(find.text("Novembro"), findsOneWidget);
      expect(find.text("45% Essenciais"), findsOneWidget);
      expect(find.text("20% Não essenciais"), findsOneWidget);
      expect(find.text("35% Sobra"), findsOneWidget);
      expect(find.byType(StrategyStatusBannerWidget), findsOneWidget);
      expect(find.text("Dentro da sua estratégia! ✅"), findsOneWidget);
      expect(find.byType(StrategyCardWidget), findsOneWidget);
      expect(find.byType(MonthlyEvolutionChartWidget), findsOneWidget);
      // 5 past months + the current one.
      expect(tester.widget<LineChart>(find.byType(LineChart)).data.lineBarsData.first.spots, hasLength(6));
      // Read by the analysis and by the financial health (FinancialHealthMobx.load).
      verify(() => env.analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(2);
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
    } );

    testWidgets( 'should be a tab: no back button and the analysis item selected', ( tester ) async {
      // Act
      await pumpPage(tester);

      // Assert
      expect(find.byType(BackButton), findsNothing);
      expect(tester.widget<BottomNavigationBarWidget>(find.byType(BottomNavigationBarWidget)).selectedIndex, 1);
    } );

    testWidgets( 'should ask to close the app when the system back is pressed', ( tester ) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Deseja sair do app?"), findsOneWidget);
      expect(find.byType(AnalysisPage), findsOneWidget);
    } );

    testWidgets( 'should show the loading state while the past months are loaded', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      when(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) => completer.future);

      // Act
      await pumpAppDeferred(tester, const AnalysisPage());

      // Assert
      // The analysis and the financial score wait for the past months.
      expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
      expect(find.byType(DistributionCardWidget), findsNothing);

      completer.complete(right(sampleAnalysisPastMonths()));
      await tester.pumpAndSettle();
      expect(find.byType(DistributionCardWidget), findsOneWidget);
    } );

    testWidgets( 'should show the error with retry when the past months fail and load again on retry', ( tester ) async {
      // Arrange
      stubPastMonths(left(ServerFailure("toast.error.server")));
      await pumpPage(tester);

      // Assert
      expect(find.text("Não foi possível carregar a sua análise."), findsOneWidget);
      expect(find.byType(DistributionCardWidget), findsNothing);

      // Act
      stubPastMonths(right(sampleAnalysisPastMonths()));
      // The financial score (first in the page) also failed and shows its own retry.
      await tapVisible(tester, find.text("Tentar novamente").last);

      // Assert
      expect(find.byType(DistributionCardWidget), findsOneWidget);
      // The retry also reloads the user data (forced).
      verify(() => env.categoryUseCase.getUserCategories()).called(2);
    } );

    testWidgets( 'should show the analysis with a notice when only the investments fail and load them on retry', ( tester ) async {
      // Arrange
      when(env.analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpPage(tester);

      // Assert
      expect(find.byType(InvestmentsMissingWidget), findsOneWidget);
      expect(find.text("Não foi possível carregar a sua análise."), findsNothing);
      expect(find.text("35% Sobra e investimentos"), findsOneWidget);
      expect(find.text("Indisponível"), findsOneWidget);

      // Act
      when(env.analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => right(<ReleaseEntity>[]));
      await tapVisible(tester, find.text("Tentar novamente"));

      // Assert
      expect(find.byType(InvestmentsMissingWidget), findsNothing);
      expect(find.text("35% Sobra"), findsOneWidget);
      // Only the analysis is loaded again.
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
    } );

    testWidgets( 'should show the error with retry when the categories of the month fail', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      // The financial score keeps its spinner without categories, so the page never settles.
      await pumpAppDeferred(tester, const AnalysisPage());
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(find.text("Não foi possível carregar a sua análise."), findsOneWidget);
      expect(find.text("Não foi possível efetuar essa operação. Tente novamente mais tarde."), findsOneWidget);

      // Act
      stubCategories(currentCategories());
      await tester.ensureVisible(find.text("Tentar novamente"));
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(DistributionCardWidget), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the analysis and show a toast when a pull to refresh fails', ( tester ) async {
      // Arrange
      await pumpPage(tester);
      stubPastMonths(left(ServerFailure("toast.error.server")));

      // Act
      await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Não foi possível efetuar essa operação. Tente novamente mais tarde."), findsOneWidget);
      expect(find.byType(DistributionCardWidget), findsOneWidget);
      expect(find.text("Não foi possível carregar a sua análise."), findsNothing);
      verify(() => env.analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(4);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the empty month and no revenue status when nothing was released', ( tester ) async {
      // Arrange
      stubCategories(const []);
      stubPastMonths(right([for ( final month in ["2026-06", "2026-07", "2026-08", "2026-09", "2026-10"] ) buildSummary(month, revenue: 0, essential: 0, nonEssential: 0)]));

      // Act
      await pumpPage(tester);

      // Assert
      expect(find.text("Nenhum lançamento neste mês."), findsOneWidget);
      expect(find.text("Sem receita neste mês"), findsOneWidget);
      expect(find.text("Ainda não há receitas lançadas nos últimos meses."), findsOneWidget);
    } );

    testWidgets( 'should show a past month selected in the month menu', ( tester ) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tapVisible(tester, find.byType(DropdownButton<String>));
      await tapVisible(tester, find.text("Outubro").last);

      // Assert
      expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value, "2026-10");
      expect(find.text("62% Essenciais"), findsOneWidget);
      expect(find.text("Atenção aos gastos essenciais"), findsOneWidget);
      expect(find.text("Seus gastos essenciais estão 12% acima da sua estratégia. Que tal revisar algumas contas fixas?"), findsOneWidget);
    } );

    testWidgets( 'should go back to the current month when it is selected in the month menu', ( tester ) async {
      // Arrange
      await pumpPage(tester);
      await tapVisible(tester, find.byType(DropdownButton<String>));
      await tapVisible(tester, find.text("Outubro").last);

      // Act
      await tapVisible(tester, find.byType(DropdownButton<String>));
      await tapVisible(tester, find.text("Novembro").last);

      // Assert
      expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value, "2026-11");
      expect(find.text("45% Essenciais"), findsOneWidget);
    } );

    testWidgets( 'should show the non-essential status of a month above that part of the strategy', ( tester ) async {
      // Arrange
      stubCategories([
        buildCategory(isRevenue: true, valueSpent: 1000000),
        buildCategory(isEssentialExpense: true, valueSpent: 400000),
        buildCategory(valueSpent: 350000),
      ]);

      // Act
      await pumpPage(tester);

      // Assert
      expect(find.text("Atenção aos gastos não essenciais"), findsOneWidget);
    } );

    testWidgets( 'should explain how to read the analysis in a dialog', ( tester ) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.byTooltip("Sobre a análise"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Como ler a análise"), findsOneWidget);
      expect(find.textContaining("A sobra é o que ficou da receita"), findsOneWidget);

      // Act
      await tester.tap(find.text("Entendi"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Como ler a análise"), findsNothing);
    } );

    testWidgets( 'should show the coming soon toast for the notifications', ( tester ) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.byTooltip("Notificações"));
      await tester.pump();

      // Assert
      expect(find.text("Em breve."), findsOneWidget);
      await settleToasts(tester);
    } );

    testWidgets( 'should open the strategy edition when Editar estratégia is tapped', ( tester ) async {
      // Arrange
      await pumpApp(tester, const AnalysisPage(), routes: [AnalysisPath().financialStrategy]);

      // Act
      await tester.ensureVisible(find.text("Editar estratégia"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Editar estratégia"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(AnalysisPath().financialStrategy)), findsOneWidget);
    } );

    testWidgets( 'should reload the categories when they belong to the previous month (the month turned)', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.currentMonthKey).thenReturn("2026-10");
      await env.categoryMobx.getCategories();
      when(() => env.categoryUseCase.currentMonthKey).thenReturn("2026-11");

      // Act
      await pumpPage(tester);

      // Assert
      verify(() => env.categoryUseCase.getUserCategories()).called(2);
      expect(env.categoryMobx.loadedMonthKey, "2026-11");
    } );

    testWidgets( 'should not reload the categories already loaded in the current month', ( tester ) async {
      // Arrange
      await env.categoryMobx.getCategories();

      // Act
      await pumpPage(tester);

      // Assert
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
    } );

    testWidgets( 'should close its cubit when the page is disposed', ( tester ) async {
      // Arrange
      final cubit = AnalysisCubit(env.analysisUseCase);
      await getIt.unregister<AnalysisCubit>();
      getIt.registerFactory<AnalysisCubit>(() => cubit);
      await pumpPage(tester);

      // Act
      await tester.pumpWidget(const SizedBox.shrink());

      // Assert
      expect(cubit.isClosed, isTrue);
    } );
  } );
}
