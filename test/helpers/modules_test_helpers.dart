import 'dart:typed_data';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:ithring_vest/core/services/language_service.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/financial_strategy_cubit.dart';
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/splash/cubit/splash_cubit.dart';
import 'package:ithring_vest/modules/categories/app/cubit/category_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_data_loader.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_detail_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_list_cubit.dart';
import 'package:ithring_vest/modules/settings/app/cubit/release_notes_cubit.dart';
import 'package:ithring_vest/modules/settings/app/cubit/settings_cubit.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:overlay_support/overlay_support.dart';

import 'fixed_clock.dart';
import 'fixtures/brokerage_fixtures.dart';
import 'fixtures/financial_health_fixtures.dart';
import 'fixtures/modules_fixtures.dart';
import 'fixtures/release_fixtures.dart';
import 'fixtures/release_note_fixtures.dart';
import 'fixtures/user_fixtures.dart';
import 'mocks.dart';
import 'pump_app.dart';
import 'quote_helpers.dart';
import 'secure_storage_mock.dart';

class MockCardUseCase extends Mock implements CardUseCase {}

/// [ConnectionMobx] that never subscribes to the connectivity_plus channels.
class TestConnectionMobx extends ConnectionMobx {
  @override
  void listenChangeConnectivityState() {}
}

/// Real global stores (MobX) built with mocked use cases, plus the module cubits, registered in
/// `getIt` exactly as the pages read them.
///
/// The cubits receive a [MockUserMobx] because `UserMobx.setUser` reaches `Session.crash`
/// (Firebase Crashlytics), which does not work in tests. Pages that read the store directly
/// (dashboard, financial score) get the real [userMobx], whose user is set with `runInAction`.
class ModulesTestEnv {
  final accountUseCase = MockAccountUseCase();
  final typeAccountUseCase = MockTypeAccountUseCase();
  final coinUseCase = MockCoinUseCase();
  final cardUseCase = MockCardUseCase();
  final categoryUseCase = MockCategoryUseCase();
  final authUseCase = MockAuthUseCase();
  final userUseCase = MockUserUseCase();
  final releaseUseCase = MockReleaseUseCase();
  final invoiceUseCase = MockInvoiceUseCase();
  final paymentMethodUseCase = MockPaymentMethodUseCase();
  final analysisUseCase = MockAnalysisUseCase();
  final goalUseCase = MockGoalUseCase();
  final healthHistoryUseCase = MockFinancialHealthHistoryUseCase();
  final appInfo = MockAppInfo();
  final releaseNoteUseCase = MockReleaseNoteUseCase();
  final brokerageNoteUseCase = MockBrokerageNoteUseCase();
  final documentPicker = MockDocumentPicker();
  final clock = FixedClock(releaseNow);
  final cubitUserMobx = MockUserMobx();
  final connectionMobx = TestConnectionMobx();

  final quoteRepo = MockQuoteRepo();
  late final QuoteMobx quoteMobx = buildQuoteMobx(repo: quoteRepo, clock: clock);
  late final AccountMobx accountMobx = AccountMobx(accountUseCase, typeAccountUseCase, coinUseCase, const AccountAggregator(), quoteMobx);
  late final CategoryMobx categoryMobx = CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), quoteMobx);
  late final CardMobx cardMobx = CardMobx(cardUseCase, accountMobx);
  late final ReleaseMobx releaseMobx = ReleaseMobx(releaseUseCase);
  late final PaymentMethodMobx paymentMethodMobx = PaymentMethodMobx(paymentMethodUseCase);
  late final GoalMobx goalMobx = GoalMobx(goalUseCase);
  late final FinancialHealthMobx financialHealthMobx = FinancialHealthMobx(accountMobx, cardMobx, categoryMobx, goalMobx, quoteMobx, analysisUseCase, healthHistoryUseCase);
  late final UserMobx userMobx = UserMobx(accountMobx, categoryMobx, cardMobx, releaseMobx, quoteMobx, paymentMethodMobx, goalMobx, financialHealthMobx, authUseCase);

  /// Registers fallbacks, default (successful and empty) stubs and every dependency in `getIt`.
  Future<void> setUp({ UserEntity? user }) async {
    registerFallbackValue(buildUser());
    registerFallbackValue(<CategoryEntity>[]);
    registerFallbackValue(sampleCard());
    registerFallbackValue(sampleAccount());
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(buildRelease());
    registerFallbackValue(const CategoryTotals());
    registerFallbackValue(buildEvaluation());
    registerFallbackValue(buildGoal());
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(buildImportItem());

    mockSecureStorage();
    await getIt.reset();
    Session.user = user ?? buildUser();

    when(accountUseCase.getUserAccounts).thenAnswer((_) async => right(<AccountEntity>[]));
    when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(<AccountEntity>[]));
    when(typeAccountUseCase.getAllTypeAccounts).thenAnswer((_) async => right(sampleTypeAccounts()));
    when(typeAccountUseCase.getUserRegisterTypeAccounts).thenAnswer((_) async => right(sampleTypeAccounts()));
    when(coinUseCase.getCoins).thenAnswer((_) async => right(sampleCoins));
    // No quotation by default (e.g. token without the module): other currencies stay apart.
    stubQuotes(quoteRepo, failure: UnauthorizedFailure("toast.error.quote_unavailable"));
    when(cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[]));
    when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(<CategoryEntity>[]));
    when(() => categoryUseCase.currentMonthKey).thenReturn(ReleaseEntity.monthKeyOf(releaseNow));
    when(categoryUseCase.getDefaultCategories).thenAnswer((_) async => right(sampleDefaultCategories()));
    when(() => categoryUseCase.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(<CategoryEntity>[]));
    when(releaseUseCase.getLastReleases).thenAnswer((_) async => right(<ReleaseEntity>[]));
    when(() => releaseUseCase.getMonthReleases(any(), after: any(named: "after"))).thenAnswer((_) async => right(<ReleaseEntity>[]));
    // No purchase is in a closed invoice by default.
    when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
    when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));
    when(() => releaseUseCase.validateDescription(any())).thenAnswer((invocation) {
      final value = ( invocation.positionalArguments.first as String ).trim();
      return ( value.isEmpty ) ? "validations.invalid.release_description" : null;
    });
    // The name rule is pure: the real one is used, so the form shows the real validations.
    when(() => categoryUseCase.validateName(any(), takenNames: any(named: "takenNames"))).thenAnswer((invocation) {
      return CategoryUseCase(MockCategoryRepo(), clock).validateName(
        invocation.positionalArguments.first as String,
        takenNames: invocation.namedArguments[#takenNames] as Iterable<String>,
      );
    });
    // Analysis: no past month by default; the current month comes from the category totals.
    when(() => analysisUseCase.currentMonthKey).thenReturn(ReleaseEntity.monthKeyOf(releaseNow));
    when(() => analysisUseCase.analysisMonthKeys).thenReturn([
      for ( int i = AnalysisUseCase.monthsCount - 1; i > 0; i-- )
        ReleaseEntity.monthKeyOf(DateTime(releaseNow.year, releaseNow.month - i)),
    ]);
    when(() => analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(<MonthlySummaryEntity>[]));
    when(analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => right(<ReleaseEntity>[]));
    when(() => analysisUseCase.currentMonth(any(), coinAcronym: any(named: "coinAcronym"), investments: any(named: "investments"))).thenAnswer((invocation) {
      final totals = invocation.positionalArguments.first as CategoryTotals;
      return MonthlySummaryEntity(
        monthKey: ReleaseEntity.monthKeyOf(releaseNow),
        revenue: totals.revenue,
        essentialSpent: totals.essentialSpent,
        nonEssentialSpent: totals.nonEssentialSpent,
        coinAcronym: invocation.namedArguments[#coinAcronym] as String,
        isInvestmentsMissing: invocation.namedArguments[#investments] == null,
      );
    });
    // Goals and financial health history: none by default; saving the current month succeeds.
    when(goalUseCase.getGoals).thenAnswer((_) async => right(<GoalEntity>[]));
    when(() => healthHistoryUseCase.currentMonthKey).thenReturn(ReleaseEntity.monthKeyOf(releaseNow));
    when(healthHistoryUseCase.now).thenReturn(releaseNow);
    when(healthHistoryUseCase.getHistory).thenAnswer((_) async => right(<FinancialHealthRecordEntity>[]));
    when(() => healthHistoryUseCase.saveCurrentMonth(any())).thenAnswer((invocation) async {
      return right(FinancialHealthRecordEntity(
        monthKey: ReleaseEntity.monthKeyOf(releaseNow),
        evaluation: invocation.positionalArguments.first as FinancialHealthEvaluationEntity,
      ));
    });
    when(() => cubitUserMobx.user).thenReturn(user ?? buildUser());
    when(() => cubitUserMobx.setUser(any())).thenAnswer((_) {});
    when(cubitUserMobx.advanceRegisterStep).thenAnswer((_) {});
    when(appInfo.version).thenAnswer((_) async => "1.0.0");
    when(() => releaseNoteUseCase.getReleaseNotes(any())).thenAnswer((_) async => right(releaseNotes));
    // Brokerage notes: no file chosen and no ticker remembered by default; each operation is
    // validated by the real (pure) rule, so the review shows the real errors.
    when(documentPicker.pickPdf).thenAnswer((_) async => null);
    when(brokerageNoteUseCase.getTickers).thenAnswer((_) async => <String, String>{});
    when(() => brokerageNoteUseCase.validateItem(any(), any())).thenAnswer((invocation) {
      return BrokerageNoteUseCase(MockBrokerageNoteRepo(), MockMonthlySummaryRepo(), clock).validateItem(
        invocation.positionalArguments.first as BrokerageImportItem,
        invocation.positionalArguments.last as String,
      );
    });

    getIt
      ..registerSingleton<ConnectionMobx>(connectionMobx)
      ..registerSingleton<QuoteMobx>(quoteMobx)
      ..registerSingleton<AccountMobx>(accountMobx)
      ..registerSingleton<CategoryMobx>(categoryMobx)
      ..registerSingleton<CardMobx>(cardMobx)
      ..registerSingleton<AppClock>(clock)
      ..registerSingleton<ReleaseMobx>(releaseMobx)
      ..registerSingleton<PaymentMethodMobx>(paymentMethodMobx)
      ..registerSingleton<GoalMobx>(goalMobx)
      ..registerSingleton<FinancialHealthMobx>(financialHealthMobx)
      ..registerSingleton<UserMobx>(userMobx)
      ..registerFactory<LoginCubit>(() => LoginCubit(authUseCase, cubitUserMobx))
      ..registerFactory<SplashCubit>(() => SplashCubit(authUseCase, cubitUserMobx))
      ..registerFactory<RegisterCubit>(() => RegisterCubit(categoryUseCase, authUseCase, coinUseCase, userUseCase, cubitUserMobx))
      ..registerFactory<CategoryFormCubit>(() => CategoryFormCubit(categoryUseCase, coinUseCase))
      ..registerFactory<ReleaseFormCubit>(() => ReleaseFormCubit(releaseUseCase, ReleaseFormDataLoader(accountMobx, cardMobx, categoryMobx, paymentMethodMobx), categoryUseCase, QuoteUseCase(quoteRepo), invoiceUseCase, clock))
      ..registerFactory<ReleaseDetailCubit>(() => ReleaseDetailCubit(releaseUseCase, invoiceUseCase, categoryUseCase, ReleaseFormDataLoader(accountMobx, cardMobx, categoryMobx, paymentMethodMobx)))
      ..registerFactory<ReleaseListCubit>(() => ReleaseListCubit(releaseUseCase, clock))
      ..registerFactory<AnalysisCubit>(() => AnalysisCubit(analysisUseCase))
      ..registerFactory<GoalFormCubit>(() => GoalFormCubit(goalUseCase))
      ..registerFactory<FinancialStrategyCubit>(() => FinancialStrategyCubit(userUseCase, cubitUserMobx))
      ..registerFactory<SettingsCubit>(() => SettingsCubit(coinUseCase, userUseCase, userMobx, appInfo))
      ..registerFactory<ReleaseNotesCubit>(() => ReleaseNotesCubit(releaseNoteUseCase, appInfo))
      ..registerFactory<BrokerageImportCubit>(() => BrokerageImportCubit(brokerageNoteUseCase, BrokerageImportDataLoader(accountMobx, typeAccountUseCase), documentPicker));
  }

  Future<void> tearDown() async {
    await getIt.reset();
    Session.user = UserEntity.empty();
  }
}

/// Waits until every overlay_support toast auto-dismisses, so no timer is left pending.
Future<void> dismissToasts( WidgetTester tester ) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

/// Pumps the app shell (same as [pumpApp]) with real module routes, starting at [initialLocation].
Future<GoRouter> pumpRouterApp(
  WidgetTester tester, {
  required List<RouteBase> routes,
  required String initialLocation,
  Object? initialExtra,
  ThemeMode themeMode = ThemeMode.light,
  bool settle = true,
} ) async {
  GoogleFonts.config.allowRuntimeFetching = false;

  tester.view.physicalSize = testScreenSize * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    navigatorKey: Session.globalContext,
    initialLocation: initialLocation,
    initialExtra: initialExtra,
    routes: routes,
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    OverlaySupport.global(
      child: MaterialApp.router(
        routerConfig: router,
        theme: Themes.lightTheme,
        darkTheme: Themes.darkTheme,
        themeMode: themeMode,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
        localizationsDelegates: [
          FlutterI18nDelegate(
            translationLoader: FileTranslationLoader(
              basePath: 'assets/languages',
              fallbackFile: 'pt',
              forcedLocale: const Locale('pt'),
            ),
          ),
          const MaterialLocalisationsDelegate(),
          const CupertinoLocalisationsDelegate(),
        ],
        debugShowCheckedModeBanner: false,
      ),
    ),
  );

  if ( settle ) {
    await tester.pumpAndSettle();
  }

  return router;
}

/// Theme modes of every golden (`<name>_light.png` and `<name>_dark.png`).
const List<ThemeMode> goldenModes = [ThemeMode.light, ThemeMode.dark];

/// Key of the [RepaintBoundary] used by [goldenBox] for widget-sized goldens.
const goldenBoxKey = ValueKey<String>("modules_golden_box");

/// Wraps a small widget so its golden has only the widget (with padding) instead of the whole screen.
Widget goldenBox( Widget child ) {
  return Scaffold(
    body: Center(
      child: RepaintBoundary(
        key: goldenBoxKey,
        child: Builder(
          builder: ( context ) => ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    ),
  );
}

/// Compares the whole app (or [finder]) against `goldens/<name>_<light|dark>.png`.
Future<void> expectGolden( WidgetTester tester, String name, ThemeMode mode, { Finder? finder } ) async {
  await expectLater(
    finder ?? find.byType(MaterialApp),
    matchesGoldenFile('goldens/${name}_${mode == ThemeMode.dark ? "dark" : "light"}.png'),
  );
}

/// Loads every image asset currently in the tree, so goldens show the real logos.
Future<void> precacheImages( WidgetTester tester ) async {
  await tester.runAsync(() async {
    for ( final element in find.byType(Image).evaluate() ) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
}

/// Loads asset images used as decoration (not as [Image] widgets) before a golden.
Future<void> precacheAssets( WidgetTester tester, List<String> assets ) async {
  final context = tester.element(find.byType(Scaffold).first);
  await tester.runAsync(() async {
    for ( final asset in assets ) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}
