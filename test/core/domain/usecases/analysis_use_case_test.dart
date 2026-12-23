import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/investment_totals.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/quote_helpers.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late MockCategoryRepo categoryRepo;
  late MockMonthlySummaryRepo summaryRepo;
  late MockReleaseRepo releaseRepo;
  late MockQuoteUseCase quoteUseCase;
  late AnalysisUseCase useCase;

  /// February 2026: the window of complete past months turns the year (2025-08 to 2026-01).
  final now = DateTime(2026, 2, 10, 9);
  const windowKeys = ["2025-08", "2025-09", "2025-10", "2025-11", "2025-12", "2026-01"];

  MonthlySummaryEntity summary( String monthKey, { int revenue = 100000, String coin = "BRL" } ) {
    return MonthlySummaryEntity(
      monthKey: monthKey,
      revenue: revenue,
      essentialSpent: 40000,
      nonEssentialSpent: 20000,
      coinAcronym: coin,
    );
  }

  /// Categories of a month: revenue, essential and non-essential in BRL plus a USD expense,
  /// which is never summed with the BRL ones (no quotation yet).
  List<CategoryEntity> monthCategories( { int revenue = 500000 } ) {
    return [
      buildCategory(isRevenue: true, valueSpent: revenue),
      buildCategory(isEssentialExpense: true, valueSpent: 200000),
      buildCategory(valueSpent: 50000),
      buildCategory(valueSpent: 99999, coinAcronym: "USD", coinSymbol: "\$"),
    ];
  }

  void stubCache( List<MonthlySummaryEntity> cached ) {
    when(() => summaryRepo.getSummaries()).thenAnswer((_) async => right(cached));
  }

  void stubMonths( { Map<String, Failure> failures = const {} } ) {
    when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((invocation) async {
      final key = invocation.namedArguments[#monthKey] as String;
      final failure = failures[key];
      if ( failure != null ) {
        return left(failure);
      }

      return right(monthCategories(revenue: 500000 + int.parse(key.split("-").last)));
    });
  }

  List<MonthlySummaryEntity> savedSummaries() {
    return verify(() => summaryRepo.saveSummaries(captureAny())).captured.single as List<MonthlySummaryEntity>;
  }

  setUpAll( () {
    registerFallbackValue(<MonthlySummaryEntity>[]);
  } );

  setUp( () {
    categoryRepo = MockCategoryRepo();
    summaryRepo = MockMonthlySummaryRepo();
    releaseRepo = MockReleaseRepo();
    // By default the months have no investment.
    when(() => releaseRepo.getMonthInvestments(any())).thenAnswer((_) async => right(<ReleaseEntity>[]));
    // By default the months have no release at all.
    when(() => releaseRepo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"))).thenAnswer((_) async => right(<ReleaseEntity>[]));
    quoteUseCase = MockQuoteUseCase();
    // By default no closing rate is available (e.g. pair outside the plan): the USD category is left out.
    when(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(<ExchangeRateEntity>[]));
    useCase = AnalysisUseCase(categoryRepo, releaseRepo, summaryRepo, const FinancialHealthUseCase(), quoteUseCase, FixedClock(now));
    when(() => summaryRepo.saveSummaries(any())).thenAnswer((_) async => right(null));
  } );

  group( 'AnalysisUseCase months', () {
    test( 'should show 6 months, including the current one', () {
      // Assert
      expect(AnalysisUseCase.monthsCount, 6);
    } );

    test( 'should use the local month of the clock as the current month', () {
      // Assert
      expect(useCase.currentMonthKey, "2026-02");
    } );

    test( 'should list the 6 complete past months oldest first, turning the year', () {
      // Assert
      expect(useCase.pastMonthKeys, windowKeys);
    } );

    test( 'should list the past months inside the same year', () {
      // Arrange
      final november = AnalysisUseCase(categoryRepo, releaseRepo, summaryRepo, const FinancialHealthUseCase(), quoteUseCase, FixedClock(DateTime(2026, 11, 30, 23, 59)));

      // Assert
      expect(november.pastMonthKeys, ["2026-05", "2026-06", "2026-07", "2026-08", "2026-09", "2026-10"]);
      expect(november.currentMonthKey, "2026-11");
    } );

    test( 'should list the past months of January from the previous year', () {
      // Arrange
      final january = AnalysisUseCase(categoryRepo, releaseRepo, summaryRepo, const FinancialHealthUseCase(), quoteUseCase, FixedClock(DateTime(2027, 1, 20)));

      // Assert
      expect(january.pastMonthKeys, ["2026-07", "2026-08", "2026-09", "2026-10", "2026-11", "2026-12"]);
    } );

    test( 'should keep one complete month more than the analysis shows', () {
      // Assert
      expect(AnalysisUseCase.completedMonthsCount, 6);
      expect(useCase.pastMonthKeys, hasLength(AnalysisUseCase.completedMonthsCount));
    } );

    test( 'should show in the analysis only the 5 most recent past months', () {
      // Assert
      expect(useCase.analysisMonthKeys, ["2025-09", "2025-10", "2025-11", "2025-12", "2026-01"]);
    } );
  } );

  group( 'AnalysisUseCase.currentMonth', () {
    test( 'should build the current month summary from the category totals', () {
      // Act
      final result = useCase.currentMonth(
        const CategoryTotals(revenue: 1000000, essentialSpent: 450000, nonEssentialSpent: 250050),
        coinAcronym: "BRL",
      );

      // Assert
      expect(result, const MonthlySummaryEntity(
        monthKey: "2026-02",
        revenue: 1000000,
        essentialSpent: 450000,
        nonEssentialSpent: 250050,
        coinAcronym: "BRL",
      ));
    } );

    test( 'should add the net investments of the month converted by the quotation of the moment', () {
      // Arrange
      final rate = buildRate("USD", "BRL", "5");
      final investments = [
        buildInvestment(amount: 100000),
        buildInvestment(operation: InvestmentOperationEnum.sell, amount: 30000),
        buildInvestment(amount: 1000, coin: usd),
      ];

      // Act
      final result = useCase.currentMonth(
        const CategoryTotals(revenue: 1000000),
        coinAcronym: "BRL",
        investments: investments,
        quotes: QuoteSnapshot(rates: [rate]),
      );

      // Assert
      // R$ 1.000,00 - R$ 300,00 + USD 10,00 x 5 = R$ 750,00.
      expect(result.investments, 75000);
      expect(result.exchangeRates, [rate]);
      expect(result.isPartial, isFalse);
      expect(result.leftover, 1000000 - 75000);
      expect(result.isInvestmentsMissing, isFalse);
    } );

    test( 'should tell that the investments are missing when they could not be loaded', () {
      // Act
      final result = useCase.currentMonth(const CategoryTotals(revenue: 1000000), coinAcronym: "BRL", investments: null);

      // Assert
      expect(result.isInvestmentsMissing, isTrue);
      expect(result.investments, 0);
      expect(result.isPartial, isFalse);
    } );
  } );

  group( 'AnalysisUseCase.investmentTotals', () {
    test( 'should never be negative when the sales are above the purchases', () {
      // Act
      final result = useCase.investmentTotals([buildInvestment(operation: InvestmentOperationEnum.sell)], userCoinAcronym: "BRL");

      // Assert
      expect(result.invested, 0);
      expect(result.usedRates, isEmpty);
    } );

    test( 'should convert a sale in another currency and never go below zero', () {
      // Arrange: R$ 100,00 bought and USD 50,00 (R$ 250,00) sold.
      final result = useCase.investmentTotals(
        [buildInvestment(amount: 10000), buildInvestment(operation: InvestmentOperationEnum.sell, amount: 5000, coin: usd)],
        userCoinAcronym: "BRL",
        quotes: QuoteSnapshot(rates: [buildRate("USD", "BRL", "5")]),
      );

      // Assert
      expect(result.invested, 0);
      expect(result.usedRates, hasLength(1));
      expect(result.isPartial, isFalse);
    } );

    test( 'should leave out an investment in a currency without quotation', () {
      // Act
      final result = useCase.investmentTotals([buildInvestment(), buildInvestment(amount: 1000, coin: usd)], userCoinAcronym: "BRL");

      // Assert
      expect(result.invested, 50000);
      expect(result.isPartial, isTrue);
    } );

    test( 'should be empty without investments', () {
      // Act
      const totals = InvestmentTotals();

      // Assert
      expect(useCase.investmentTotals(const [], userCoinAcronym: "BRL").invested, totals.invested);
      expect(totals.isPartial, isFalse);
    } );
  } );

  group( 'AnalysisUseCase.getCurrentMonthInvestments', () {
    test( 'should read the investment releases of the current month', () async {
      // Arrange
      when(() => releaseRepo.getMonthInvestments("2026-02")).thenAnswer((_) async => right([buildInvestment()]));

      // Act
      final result = await useCase.getCurrentMonthInvestments();

      // Assert
      expect(result.getRight().toNullable(), [buildInvestment()]);
    } );
  } );

  group( 'AnalysisUseCase.getPastMonths investments', () {
    test( 'should add the net investments of each past month and convert them by the closing rate', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => releaseRepo.getMonthInvestments(any())).thenAnswer((_) async => right([buildInvestment(amount: 1000, coin: jpy)]));
      final closing = buildRate("JPY", "BRL", "6");
      when(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey"))).thenAnswer((_) async => right([closing]));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final pairs = verify(() => quoteUseCase.getMonthClosingRates(captureAny(), monthKey: "2025-09")).captured.single as List<String>;
      expect(pairs, unorderedEquals(["USD-BRL", "JPY-BRL"]));
      final first = result.getRight().toNullable()?.first;
      // JPY 10 x 6 = R$ 60,00; the USD category has no closing rate (partial).
      expect(first?.investments, 6000);
      expect(first?.exchangeRates, [closing]);
      expect(first?.isPartial, isTrue);
    } );

    test( 'should sum the investments of a month only in the user currency without asking a closing rate', () async {
      // Arrange
      stubCache(const []);
      when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(const []));
      when(() => releaseRepo.getMonthInvestments(any())).thenAnswer((_) async => right([buildInvestment()]));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getRight().toNullable()?.every((month) => month.investments == 50000), isTrue);
      verifyNever(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey")));
    } );

    test( 'should return the failure of the investments and keep the other months', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => releaseRepo.getMonthInvestments(any())).thenAnswer((invocation) async {
        final key = invocation.positionalArguments.first as String;
        return ( key == "2025-10" ) ? left(ServerFailure("toast.error.server")) : right(<ReleaseEntity>[]);
      });

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      final saved = savedSummaries();
      expect(saved.map((month) => month.monthKey), isNot(contains("2025-10")));
      expect(saved, hasLength(5));
    } );
  } );

  group( 'AnalysisUseCase.getPastMonths releases', () {
    test( 'should ask a single release of each missing month and mark the months that have one', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => releaseRepo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"))).thenAnswer((invocation) async {
        final key = invocation.namedArguments[#monthKey] as String;
        return right(( key == "2025-12" ) ? [buildRelease()] : <ReleaseEntity>[]);
      });

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable() ?? [];
      expect(months.where((month) => month.hasReleases).map((month) => month.monthKey), ["2025-12"]);
      for ( final key in windowKeys ) {
        verify(() => releaseRepo.getMonthReleases(monthKey: key, limit: 1)).called(1);
      }
    } );

    test( 'should keep the releases flag of a month converted by the closing rate', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => releaseRepo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"))).thenAnswer((_) async => right([buildRelease()]));
      when(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey"))).thenAnswer((_) async => right([buildRate("USD", "BRL", "5")]));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable() ?? [];
      expect(months.every((month) => month.hasReleases && !month.isPartial), isTrue);
    } );

    test( 'should return the failure of the releases and keep the other months', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => releaseRepo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"))).thenAnswer((invocation) async {
        final key = invocation.namedArguments[#monthKey] as String;
        return ( key == "2025-10" ) ? left(ServerFailure("toast.error.server")) : right(<ReleaseEntity>[]);
      });

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      final saved = savedSummaries();
      expect(saved.map((month) => month.monthKey), isNot(contains("2025-10")));
      expect(saved, hasLength(5));
    } );
  } );

  group( 'AnalysisUseCase.getPastMonths', () {
    test( 'should return the cached months without reading Firestore when every month is cached', () async {
      // Arrange
      // Out of order on purpose: the result follows the month order.
      stubCache([for ( final key in windowKeys.reversed ) summary(key)]);

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getRight().toNullable(), [for ( final key in windowKeys ) summary(key)]);
      verifyNever(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey")));
      verifyNever(() => summaryRepo.saveSummaries(any()));
    } );

    test( 'should read every month from Firestore when the cache is empty and save them', () async {
      // Arrange
      stubCache(const []);
      stubMonths();

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable();
      expect(months?.map((month) => month.monthKey), windowKeys);
      // Without a closing rate for USD, only the BRL categories are summed and the month is partial.
      // The 4 categories are counted; the USD one is compared with its limit in its own currency.
      expect(months?.first, const MonthlySummaryEntity(
        monthKey: "2025-08",
        revenue: 500008,
        essentialSpent: 200000,
        nonEssentialSpent: 50000,
        coinAcronym: "BRL",
        isPartial: true,
        categoriesCount: 4,
        categoriesWithLimit: 3,
        categoriesWithinLimit: 2,
      ));
      for ( final key in windowKeys ) {
        verify(() => categoryRepo.getUserCategories(monthKey: key)).called(1);
      }
      expect(savedSummaries(), months);
    } );

    test( 'should read only the months missing from the cache', () async {
      // Arrange
      stubCache([summary("2025-10"), summary("2025-12")]);
      stubMonths();

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable() ?? [];
      expect(months.map((month) => month.monthKey), windowKeys);
      expect(months[2], summary("2025-10"));
      expect(months[4], summary("2025-12"));
      verify(() => categoryRepo.getUserCategories(monthKey: "2025-08")).called(1);
      verify(() => categoryRepo.getUserCategories(monthKey: "2025-09")).called(1);
      verify(() => categoryRepo.getUserCategories(monthKey: "2025-11")).called(1);
      verify(() => categoryRepo.getUserCategories(monthKey: "2026-01")).called(1);
      verifyNever(() => categoryRepo.getUserCategories(monthKey: "2025-10"));
      verifyNever(() => categoryRepo.getUserCategories(monthKey: "2025-12"));
    } );

    test( 'should read again a month cached in another currency', () async {
      // Arrange
      stubCache([for ( final key in windowKeys ) summary(key, coin: ( key == "2025-11" ) ? "USD" : "BRL")]);
      stubMonths();

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      verify(() => categoryRepo.getUserCategories(monthKey: "2025-11")).called(1);
      verifyNoMoreInteractions(categoryRepo);
      final months = result.getRight().toNullable() ?? [];
      expect(months.every((month) => month.coinAcronym == "BRL"), isTrue);
      expect(months[3].revenue, 500011);
    } );

    test( 'should drop the cached months outside the window when saving', () async {
      // Arrange
      stubCache([summary("2025-07"), summary("2025-08"), summary("2026-02")]);
      stubMonths();

      // Act
      await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final saved = savedSummaries();
      expect(saved.map((month) => month.monthKey), windowKeys);
      expect(saved.first, summary("2025-08"));
      verifyNever(() => categoryRepo.getUserCategories(monthKey: "2025-07"));
      verifyNever(() => categoryRepo.getUserCategories(monthKey: "2025-08"));
    } );

    test( 'should treat a cache read failure as an empty cache', () async {
      // Arrange
      when(() => summaryRepo.getSummaries()).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      stubMonths();

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getRight().toNullable()?.map((month) => month.monthKey), windowKeys);
      verify(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).called(6);
    } );

    test( 'should return the failure but still save the months that were read', () async {
      // Arrange
      stubCache([summary("2025-09")]);
      stubMonths(failures: {"2025-11": ServerFailure("toast.error.server")});

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      expect(savedSummaries().map((month) => month.monthKey), ["2025-08", "2025-09", "2025-10", "2025-12", "2026-01"]);
    } );

    test( 'should return the failure of the oldest failing month when many fail', () async {
      // Arrange
      stubCache(const []);
      stubMonths(failures: {
        "2025-10": UnauthorizedFailure("toast.error.fail_get_user"),
        "2026-01": ServerFailure("toast.error.server"),
      });

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );

    test( 'should return the months even when the cache can not be saved', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => summaryRepo.saveSummaries(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getRight().toNullable(), hasLength(6));
    } );

    test( 'should not ask a closing rate for a month only in the user currency', () async {
      // Arrange
      stubCache(const []);
      when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right([
        buildCategory(isRevenue: true, valueSpent: 100000),
        buildCategory(valueSpent: 1000, coinAcronym: ""),
      ]));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      verifyNever(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey")));
      final months = result.getRight().toNullable() ?? [];
      expect(months.every((month) => !month.isPartial && month.exchangeRates.isEmpty), isTrue);
      expect(savedSummaries(), hasLength(6));
    } );

    test( 'should convert the other currencies by the closing rate of each month and keep the rates', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      final closing = buildRate("USD", "BRL", "5.25", quotedAt: DateTime.utc(2025, 9, 30));
      when(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey"))).thenAnswer((_) async => right([closing]));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      for ( final key in windowKeys ) {
        verify(() => quoteUseCase.getMonthClosingRates(["USD-BRL"], monthKey: key)).called(1);
      }
      final first = result.getRight().toNullable()?.first;
      // USD 999.99 x 5.25 = R$ 5.249,95 (524994.75 rounded half-even) added to the R$ 500,00 non-essential.
      expect(first?.nonEssentialSpent, 50000 + 524995);
      expect(first?.exchangeRates, [closing]);
      expect(first?.isPartial, isFalse);
      expect(savedSummaries(), hasLength(6));
    } );

    test( 'should show a month without its closing rate as partial and not cache it', () async {
      // Arrange
      stubCache(const []);
      stubMonths();
      when(() => quoteUseCase.getMonthClosingRates(any(), monthKey: any(named: "monthKey"))).thenAnswer((invocation) async {
        final key = invocation.namedArguments[#monthKey] as String;
        if ( key == "2025-11" ) {
          return left(ServerFailure("toast.error.quote_unavailable"));
        }

        return right([buildRate("USD", "BRL", "5")]);
      });

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      // A missing quotation is not a failure of the analysis: the months are still returned.
      final months = result.getRight().toNullable() ?? [];
      expect(months, hasLength(6));
      final november = months.firstWhere((month) => month.monthKey == "2025-11");
      expect(november.isPartial, isTrue);
      expect(november.exchangeRates, isEmpty);
      expect(november.nonEssentialSpent, 50000);
      // Only the months with the closing rate are cached; November is tried again later.
      expect(savedSummaries().map((month) => month.monthKey), ["2025-08", "2025-09", "2025-10", "2025-12", "2026-01"]);
    } );

    test( 'should ask one pair per currency, never the user currency itself', () async {
      // Arrange
      stubCache(const []);
      when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right([
        buildCategory(valueSpent: 100, coinAcronym: "USD", coinSymbol: "\$"),
        buildCategory(valueSpent: 200, coinAcronym: "USD", coinSymbol: "\$"),
        buildCategory(valueSpent: 300, coinAcronym: "EUR", coinSymbol: "€"),
        buildCategory(valueSpent: 400),
      ]));

      // Act
      await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final pairs = verify(() => quoteUseCase.getMonthClosingRates(captureAny(), monthKey: "2025-09")).captured.single as List<String>;
      expect(pairs, unorderedEquals(["USD-BRL", "EUR-BRL"]));
    } );

    test( 'should keep a month without categories as a summary without values', () async {
      // Arrange
      stubCache(const []);
      when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(const []));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable() ?? [];
      expect(months, hasLength(6));
      expect(months.every((month) => month.total == 0), isTrue);
    } );
  } );
}
