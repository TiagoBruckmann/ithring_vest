import 'package:flutter/services.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/datasource/release_note_data_source.dart';
import 'package:ithring_vest/core/data/repositories/release_note_repo.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/app_info.dart';
import 'package:ithring_vest/core/domain/source/local/document_picker.dart';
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
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/core/routes/router_register.dart';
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

import 'integration_fixtures.dart';
import 'integration_mocks.dart';
import 'platform_mocks.dart';

/// Phone-sized surface (logical pixels) used by every flow.
const Size flowScreenSize = Size( 390, 844 );

/// Toasts (overlay_support) stay 4 seconds on screen.
const Duration toastDuration = Duration( seconds: 5 );

/// Runs once per file: fonts, fake Firebase core and mocktail fallback values.
Future<void> setUpFlowEnvironment() async {
  await loadSdkFonts();
  await mockFirebaseCore();

  registerFallbackValue(buildUser());
  registerFallbackValue(UserFinancialBalanceEntity.default503020());
  registerFallbackValue(const AccountEntity.empty());
  registerFallbackValue(const CardEntity.empty());
  registerFallbackValue(<CategoryEntity>[]);
  registerFallbackValue(const CategoryEntity.empty());
  registerFallbackValue(DateTime(2000));
  registerFallbackValue(const CategoryTotals());
  registerFallbackValue(FinancialHealthEvaluationEntity(
    score: null,
    level: null,
    isComplete: false,
    dataConfidence: 0,
    pillars: const [],
    netWorth: 0,
    coinAcronym: "BRL",
    evaluatedAt: DateTime(2026),
    matrixVersion: 1,
  ));
  registerFallbackValue(ReleaseEntity(type: ReleaseTypeEnum.expense, description: "", amount: 0, date: DateTime(2026), coin: brl));
  // Brokerage notes: the operation of the review and the bytes of the chosen PDF.
  registerFallbackValue(BrokerageImportItem(
    operation: const BrokerageOperationEntity(
      operation: InvestmentOperationEnum.buy,
      market: BrokerageMarketEnum.spot,
      security: "",
      quantity: 0,
      price: 0,
      grossAmount: 0,
    ),
    ticker: "",
  ));
  registerFallbackValue(Uint8List(0));
}

/// The real app wiring (stores, cubits, router, theme, i18n) with every UseCase mocked.
///
/// Create one per test (`setUp`), adjust the stubs and call [pumpIthringVestApp].
/// [dispose] resets getIt and the session, so no state leaks between flows.
class AppHarness {

  final MockAuthUseCase authUseCase = MockAuthUseCase();
  final MockAccountUseCase accountUseCase = MockAccountUseCase();
  final MockCardUseCase cardUseCase = MockCardUseCase();
  final MockCategoryUseCase categoryUseCase = MockCategoryUseCase();
  final MockCoinUseCase coinUseCase = MockCoinUseCase();
  final MockTypeAccountUseCase typeAccountUseCase = MockTypeAccountUseCase();
  final MockUserUseCase userUseCase = MockUserUseCase();
  final MockReleaseUseCase releaseUseCase = MockReleaseUseCase();
  final MockInvoiceUseCase invoiceUseCase = MockInvoiceUseCase();
  final MockPaymentMethodUseCase paymentMethodUseCase = MockPaymentMethodUseCase();
  final MockAnalysisUseCase analysisUseCase = MockAnalysisUseCase();
  final MockQuoteRepo quoteRepo = MockQuoteRepo();
  final MockGoalUseCase goalUseCase = MockGoalUseCase();
  final MockFinancialHealthHistoryUseCase healthHistoryUseCase = MockFinancialHealthHistoryUseCase();
  final MockBrokerageNoteUseCase brokerageNoteUseCase = MockBrokerageNoteUseCase();
  final MockDocumentPicker documentPicker = MockDocumentPicker();

  /// Goals returned for the user; none by default.
  List<GoalEntity> goals = [];

  /// Past months returned for the analysis (oldest first); none by default.
  List<MonthlySummaryEntity> pastMonths = [];

  /// Releases returned for the dashboard ("last transactions").
  List<ReleaseEntity> releases = [];

  /// Backing map of the mocked flutter_secure_storage.
  late Map<String, String> secureStorage;

  /// What the mocked "backend" returns for the user accounts and cards; tests can change them
  /// (e.g. add the created account) and the stores read them on the next load.
  List<AccountEntity> accounts = [];
  List<AccountEntity> inactiveAccounts = [];
  List<CardEntity> cards = [];

  UserMobx get userMobx => getIt<UserMobx>();
  AccountMobx get accountMobx => getIt<AccountMobx>();
  CardMobx get cardMobx => getIt<CardMobx>();
  CategoryMobx get categoryMobx => getIt<CategoryMobx>();
  ReleaseMobx get releaseMobx => getIt<ReleaseMobx>();

  Future<void> setUp({ Map<String, String>? storage }) async {
    await getIt.reset();
    Session.user = UserEntity.empty();
    secureStorage = mockSecureStorage(storage);

    _register();
    _stubDefaults();
  }

  Future<void> dispose() async {
    await getIt.reset();
    Session.user = UserEntity.empty();
  }

  /// Firebase Auth session restored by the splash ("lembrar de mim").
  void signIn( UserEntity user ) {
    when(authUseCase.verifyConnection).thenAnswer((_) async => right(user));
  }

  void _register() {
    getIt
      ..registerFactory<AccountAggregator>(() => const AccountAggregator())
      ..registerFactory<FinancialHealthUseCase>(() => const FinancialHealthUseCase())
      ..registerSingleton<ConnectionMobx>(FakeConnectionMobx())
      ..registerFactory<AuthUseCase>(() => authUseCase)
      ..registerFactory<AccountUseCase>(() => accountUseCase)
      ..registerFactory<CardUseCase>(() => cardUseCase)
      ..registerFactory<CategoryUseCase>(() => categoryUseCase)
      ..registerFactory<CoinUseCase>(() => coinUseCase)
      ..registerFactory<TypeAccountUseCase>(() => typeAccountUseCase)
      ..registerFactory<UserUseCase>(() => userUseCase)
      ..registerFactory<ReleaseUseCase>(() => releaseUseCase)
      ..registerFactory<PaymentMethodUseCase>(() => paymentMethodUseCase)
      ..registerFactory<AnalysisUseCase>(() => analysisUseCase)
      ..registerFactory<GoalUseCase>(() => goalUseCase)
      ..registerFactory<FinancialHealthHistoryUseCase>(() => healthHistoryUseCase)
      ..registerFactory<BrokerageNoteUseCase>(() => brokerageNoteUseCase)
      ..registerFactory<DocumentPicker>(() => documentPicker)
      ..registerLazySingleton<AppClock>(() => const AppClock())
      ..registerLazySingleton<ReleaseMobx>(() => ReleaseMobx(getIt()))
      ..registerLazySingleton<PaymentMethodMobx>(() => PaymentMethodMobx(getIt()))
      ..registerLazySingleton<QuoteMobx>(() => QuoteMobx(QuoteUseCase(quoteRepo), getIt()))
      ..registerLazySingleton<CategoryMobx>(() => CategoryMobx(getIt(), getIt(), getIt()))
      ..registerLazySingleton<AccountMobx>(() => AccountMobx(getIt(), getIt(), getIt(), getIt(), getIt()))
      ..registerLazySingleton<CardMobx>(() => CardMobx(getIt(), getIt()))
      ..registerLazySingleton<GoalMobx>(() => GoalMobx(getIt()))
      ..registerLazySingleton<FinancialHealthMobx>(() => FinancialHealthMobx(getIt(), getIt(), getIt(), getIt(), getIt(), getIt(), getIt()))
      ..registerLazySingleton<UserMobx>(() => UserMobx(getIt(), getIt(), getIt(), getIt(), getIt(), getIt(), getIt(), getIt(), getIt()))
      ..registerFactory<SplashCubit>(() => SplashCubit(getIt(), getIt()))
      ..registerFactory<LoginCubit>(() => LoginCubit(getIt(), getIt()))
      ..registerFactory<RegisterCubit>(() => RegisterCubit(getIt(), getIt(), getIt(), getIt(), getIt()))
      ..registerFactory<CategoryFormCubit>(() => CategoryFormCubit(getIt(), getIt()))
      ..registerFactory<ReleaseFormCubit>(() => ReleaseFormCubit(getIt(), ReleaseFormDataLoader(getIt(), getIt(), getIt(), getIt()), getIt(), QuoteUseCase(quoteRepo), invoiceUseCase, getIt()))
      ..registerFactory<ReleaseDetailCubit>(() => ReleaseDetailCubit(getIt(), invoiceUseCase, getIt(), ReleaseFormDataLoader(getIt(), getIt(), getIt(), getIt())))
      ..registerFactory<ReleaseListCubit>(() => ReleaseListCubit(getIt(), getIt()))
      ..registerFactory<AnalysisCubit>(() => AnalysisCubit(getIt()))
      ..registerFactory<GoalFormCubit>(() => GoalFormCubit(getIt()))
      ..registerFactory<FinancialStrategyCubit>(() => FinancialStrategyCubit(getIt(), getIt()))
      ..registerLazySingleton<AppInfo>(() => const AppInfo())
      ..registerFactory<SettingsCubit>(() => SettingsCubit(getIt(), getIt(), getIt(), getIt()))
      // Real release notes: reads the files shipped in assets/release_notes.
      ..registerFactory<BrokerageImportCubit>(() => BrokerageImportCubit(getIt(), BrokerageImportDataLoader(getIt(), getIt()), getIt()))
      ..registerFactory<ReleaseNotesCubit>(() => ReleaseNotesCubit(ReleaseNoteUseCase(ReleaseNoteRepoImpl(ReleaseNoteDataSourceImpl(rootBundle))), getIt()));
  }

  /// Same paging as the data source: releases of the budget month, most recent first, 15 per page
  /// after the last release of the previous page.
  List<ReleaseEntity> _monthPage( DateTime month, ReleaseEntity? after ) {
    final monthKey = ReleaseEntity.monthKeyOf(month);
    final ordered = releases.where((release) => release.monthKey == monthKey).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final start = ( after == null ) ? 0 : ordered.indexWhere((release) => release.id == after.id) + 1;
    return ordered.skip(start).take(ReleaseUseCase.pageSize).toList();
  }

  void _stubDefaults() {
    // No Firebase Auth session: the splash goes to the presentation.
    when(authUseCase.verifyConnection).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.user_unauthorized")));
    when(authUseCase.logout).thenAnswer((_) async => const Right<Failure, void>(null));

    when(coinUseCase.getCoins).thenAnswer((_) async => right([brl, usd]));
    // No quotation by default: other currencies stay apart.
    when(quoteRepo.getAvailablePairs).thenAnswer((_) async => right(const {"USD-BRL", "BRL-USD", "BTC-BRL", "ETH-BRL"}));
    when(() => quoteRepo.getLastRates(any())).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.quote_unavailable")));
    when(typeAccountUseCase.getUserRegisterTypeAccounts).thenAnswer((_) async => right(typeAccounts));
    when(typeAccountUseCase.getAllTypeAccounts).thenAnswer((_) async => right(typeAccounts));
    // Brokerage notes: no file chosen and no ticker remembered by default; each operation is
    // validated by the real (pure) rule.
    when(documentPicker.pickPdf).thenAnswer((_) async => null);
    when(brokerageNoteUseCase.getTickers).thenAnswer((_) async => <String, String>{});
    when(() => brokerageNoteUseCase.validateItem(any(), any())).thenAnswer((invocation) {
      return BrokerageNoteUseCase(MockBrokerageNoteRepo(), MockMonthlySummaryRepo(), const AppClock()).validateItem(
        invocation.positionalArguments.first as BrokerageImportItem,
        invocation.positionalArguments.last as String,
      );
    });

    when(categoryUseCase.getDefaultCategories).thenAnswer((_) async => right(defaultCategories));
    when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(userCategories()));
    when(() => categoryUseCase.currentMonthKey).thenReturn(ReleaseEntity.monthKeyOf(const AppClock().now()));
    // Pure rule (name length and repeated name): keeps the real behavior.
    when(() => categoryUseCase.validateName(any(), takenNames: any(named: "takenNames"))).thenAnswer((invocation) {
      return CategoryUseCase(MockCategoryRepo(), const AppClock()).validateName(
        invocation.positionalArguments.first as String,
        takenNames: invocation.namedArguments[#takenNames] as Iterable<String>,
      );
    });

    when(accountUseCase.getUserAccounts).thenAnswer((_) async => right(hierarchy(accounts)));
    when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right(hierarchy(inactiveAccounts)));
    when(cardUseCase.getCards).thenAnswer((_) async => right(List.of(cards)));

    when(releaseUseCase.getLastReleases).thenAnswer((_) async => right(List.of(releases)));
    when(() => releaseUseCase.getMonthReleases(any(), after: any(named: "after"))).thenAnswer((invocation) async {
      return right(_monthPage(invocation.positionalArguments.first as DateTime, invocation.namedArguments[#after] as ReleaseEntity?));
    });
    when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(paymentMethods));
    when(() => categoryUseCase.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(userCategories()));
    // No purchase is in a closed invoice by default.
    when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
    // Pure rule (description length): keeps the real behavior.
    when(() => releaseUseCase.validateDescription(any())).thenAnswer((invocation) {
      final value = ( invocation.positionalArguments.first as String ).trim();
      return ( value.isEmpty || value.length > ReleaseUseCase.descriptionMaxLength ) ? "validations.invalid.release_description" : null;
    });

    // Analysis: the current month comes from the category totals, like the real use case.
    final currentMonthKey = ReleaseEntity.monthKeyOf(const AppClock().now());
    when(() => analysisUseCase.currentMonthKey).thenReturn(currentMonthKey);
    when(() => analysisUseCase.analysisMonthKeys).thenAnswer((_) {
      final now = const AppClock().now();
      return [
        for ( int i = AnalysisUseCase.monthsCount - 1; i > 0; i-- )
          ReleaseEntity.monthKeyOf(DateTime(now.year, now.month - i)),
      ];
    });
    when(() => analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => right(List.of(pastMonths)));
    when(analysisUseCase.getCurrentMonthInvestments).thenAnswer((_) async => right(<ReleaseEntity>[]));
    when(() => analysisUseCase.currentMonth(any(), coinAcronym: any(named: "coinAcronym"), investments: any(named: "investments"))).thenAnswer((invocation) {
      final totals = invocation.positionalArguments.first as CategoryTotals;
      return MonthlySummaryEntity(
        monthKey: currentMonthKey,
        revenue: totals.revenue,
        essentialSpent: totals.essentialSpent,
        nonEssentialSpent: totals.nonEssentialSpent,
        coinAcronym: invocation.namedArguments[#coinAcronym] as String,
        isInvestmentsMissing: invocation.namedArguments[#investments] == null,
      );
    });

    // Goals and financial health history: the evaluation of the current month is "saved" as is.
    when(goalUseCase.getGoals).thenAnswer((_) async => right(List.of(goals)));
    when(() => healthHistoryUseCase.currentMonthKey).thenReturn(currentMonthKey);
    when(healthHistoryUseCase.now).thenAnswer((_) => const AppClock().now());
    when(healthHistoryUseCase.getHistory).thenAnswer((_) async => right(<FinancialHealthRecordEntity>[]));
    when(() => healthHistoryUseCase.saveCurrentMonth(any())).thenAnswer((invocation) async {
      return right(FinancialHealthRecordEntity(
        monthKey: currentMonthKey,
        evaluation: invocation.positionalArguments.first as FinancialHealthEvaluationEntity,
      ));
    });

    // Pure rule (closing day before due day): keeps the real behavior.
    when(() => cardUseCase.isValidDates(any())).thenAnswer((invocation) {
      final card = invocation.positionalArguments.first as CardEntity;
      return card.closedDate < card.dueDate;
    });
  }

}

/// Pumps the same shell as `main.dart` (OverlaySupport + MaterialApp.router with
/// [RouterRegister.router], light/dark themes and the language_service delegates), starting at
/// the splash like the real app. Firebase is never initialized for real.
///
/// [settle] false only pumps frames for a while: use it when a spinner stays on screen
/// (e.g. a load failure), because `pumpAndSettle` would never finish.
Future<void> pumpIthringVestApp( WidgetTester tester, { bool settle = true } ) async {
  tester.view.physicalSize = flowScreenSize * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  tester.platformDispatcher.localesTestValue = const [Locale( "pt", "BR" )];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  // The router is a static singleton: every flow starts again from the splash.
  RouterRegister.router.go(AuthPath.splashPath.splash);

  await tester.pumpWidget(
    OverlaySupport(
      child: MaterialApp.router(
        routerConfig: RouterRegister.router,
        title: "IthringVest",
        theme: Themes.lightTheme,
        darkTheme: Themes.darkTheme,
        supportedLocales: supportedLocale,
        localizationsDelegates: localizationsDelegate,
        debugShowCheckedModeBanner: false,
        builder: ( context, child ) {

          final theme = Theme.of(context);

          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: child,
          );

        },
      ),
    ),
  );

  if ( !settle ) {
    return pumpFor(tester, const Duration( seconds: 2 ));
  }

  await tester.pumpAndSettle();
}

/// Translates [key] with the loaded pt-BR file, so assertions follow the real texts.
String tr( String key, { Map<String, String>? params } ) {
  final context = Session.globalContext.currentContext;
  if ( context == null ) {
    throw StateError("pumpIthringVestApp must be called before tr()");
  }

  return FlutterI18n.translate(context, key, translationParams: params);
}

/// Scrolls until [finder] is visible and taps it.
Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
  await hideKeyboard(tester);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// On a real device `enterText` opens the soft keyboard, which shrinks the screen asynchronously
/// (after the tap offset was computed), so a tap could land outside the button. Closes it and waits
/// for the insets to settle; on the host (no keyboard) nothing is focused after the first frame.
Future<void> hideKeyboard( WidgetTester tester ) async {
  final focus = FocusManager.instance.primaryFocus;
  // The focused node's context is the Focus widget built inside EditableText, so look upwards.
  final isTextField = focus?.context?.findAncestorWidgetOfExactType<EditableText>() != null;
  if ( focus != null && isTextField ) {
    focus.unfocus();
    await tester.pumpAndSettle();
  }

  // Real time: the platform sends the new view insets some frames after the keyboard starts closing.
  const step = Duration( milliseconds: 100 );
  for ( var waited = Duration.zero; waited < const Duration( seconds: 3 ); waited += step ) {
    if ( tester.view.viewInsets.bottom == 0 ) {
      break;
    }
    await Future<void>.delayed(step);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Pumps frames for [duration] without waiting for every animation to stop (spinners never do).
Future<void> pumpFor( WidgetTester tester, Duration duration ) async {
  const step = Duration( milliseconds: 100 );
  for ( var elapsed = Duration.zero; elapsed < duration; elapsed += step ) {
    await tester.pump(step);
  }
}

/// Lets the toasts expire and unmounts the app, so no timer or reaction survives the test.
Future<void> finishFlow( WidgetTester tester ) async {
  await pumpFor(tester, toastDuration);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}
