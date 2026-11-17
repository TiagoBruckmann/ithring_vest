import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late MockCategoryRepo categoryRepo;
  late MockMonthlySummaryRepo summaryRepo;
  late AnalysisUseCase useCase;

  /// February 2026: the window of past months turns the year (2025-09 to 2026-01).
  final now = DateTime(2026, 2, 10, 9);
  const windowKeys = ["2025-09", "2025-10", "2025-11", "2025-12", "2026-01"];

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
    useCase = AnalysisUseCase(categoryRepo, summaryRepo, const FinancialHealthUseCase(), FixedClock(now));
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

    test( 'should list the 5 past months oldest first, turning the year', () {
      // Assert
      expect(useCase.pastMonthKeys, windowKeys);
    } );

    test( 'should list the past months inside the same year', () {
      // Arrange
      final november = AnalysisUseCase(categoryRepo, summaryRepo, const FinancialHealthUseCase(), FixedClock(DateTime(2026, 11, 30, 23, 59)));

      // Assert
      expect(november.pastMonthKeys, ["2026-06", "2026-07", "2026-08", "2026-09", "2026-10"]);
      expect(november.currentMonthKey, "2026-11");
    } );

    test( 'should list the past months of January from the previous year', () {
      // Arrange
      final january = AnalysisUseCase(categoryRepo, summaryRepo, const FinancialHealthUseCase(), FixedClock(DateTime(2027, 1, 20)));

      // Assert
      expect(january.pastMonthKeys, ["2026-08", "2026-09", "2026-10", "2026-11", "2026-12"]);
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
      // Only the BRL categories are summed (the USD expense is ignored).
      expect(months?.first, const MonthlySummaryEntity(
        monthKey: "2025-09",
        revenue: 500009,
        essentialSpent: 200000,
        nonEssentialSpent: 50000,
        coinAcronym: "BRL",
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
      expect(months[1], summary("2025-10"));
      expect(months[3], summary("2025-12"));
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
      expect(months[2].revenue, 500011);
    } );

    test( 'should drop the cached months outside the window when saving', () async {
      // Arrange
      stubCache([summary("2025-08"), summary("2025-09"), summary("2026-02")]);
      stubMonths();

      // Act
      await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final saved = savedSummaries();
      expect(saved.map((month) => month.monthKey), windowKeys);
      expect(saved.first, summary("2025-09"));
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
      verify(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).called(5);
    } );

    test( 'should return the failure but still save the months that were read', () async {
      // Arrange
      stubCache([summary("2025-09")]);
      stubMonths(failures: {"2025-11": ServerFailure("toast.error.server")});

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      expect(savedSummaries().map((month) => month.monthKey), ["2025-09", "2025-10", "2025-12", "2026-01"]);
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
      expect(result.getRight().toNullable(), hasLength(5));
    } );

    test( 'should keep a month without categories as a summary without values', () async {
      // Arrange
      stubCache(const []);
      when(() => categoryRepo.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => right(const []));

      // Act
      final result = await useCase.getPastMonths(coinAcronym: "BRL");

      // Assert
      final months = result.getRight().toNullable() ?? [];
      expect(months, hasLength(5));
      expect(months.every((month) => month.total == 0), isTrue);
    } );
  } );
}
