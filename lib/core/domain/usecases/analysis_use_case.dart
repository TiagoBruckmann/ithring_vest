import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';

/// Monthly totals shown by the analysis (current month and the previous ones).
///
/// Past months are kept in a local cache: their categories only change when a release is created
/// with a date in that month, which invalidates the month ([ReleaseUseCase.createRelease]). So each
/// past month is read from Firestore once (e.g. when the month turns), never on every opening.
/// The current month is never cached; it comes from the categories already loaded (`CategoryMobx`).
///
/// Categories in other currencies are converted by the closing rate of their month (last business
/// day with a quotation), kept with the summary. If that rate cannot be fetched, the month is shown
/// without them and is not cached, so it is tried again later.
@injectable
class AnalysisUseCase {
  final CategoryRepo _categoryRepo;
  final MonthlySummaryRepo _summaryRepo;
  final FinancialHealthUseCase _financialHealthUseCase;
  final QuoteUseCase _quoteUseCase;
  final AppClock _clock;
  AnalysisUseCase( this._categoryRepo, this._summaryRepo, this._financialHealthUseCase, this._quoteUseCase, this._clock );

  /// Months shown by the analysis, including the current one.
  static const int monthsCount = 6;

  String get currentMonthKey => ReleaseEntity.monthKeyOf(_clock.now());

  /// Keys (yyyy-MM, local) of the months before the current one, oldest first.
  List<String> get pastMonthKeys {
    final now = _clock.now();
    return [
      for ( int i = monthsCount - 1; i > 0; i-- )
        ReleaseEntity.monthKeyOf(DateTime(now.year, now.month - i)),
    ];
  }

  /// Summary of the current month from its categories [totals].
  MonthlySummaryEntity currentMonth( CategoryTotals totals, { required String coinAcronym }) {
    return _summary(currentMonthKey, totals, coinAcronym);
  }

  /// Past months, oldest first. Only the months missing from the cache (or cached in another
  /// currency) are read from Firestore; the cache keeps just the months of the window.
  Future<Either<Failure, List<MonthlySummaryEntity>>> getPastMonths({ required String coinAcronym }) async {
    final keys = pastMonthKeys;
    final cached = ( await _summaryRepo.getSummaries() ).getOrElse(( _ ) => const []);
    final byMonth = {
      for ( final summary in cached )
        if ( summary.coinAcronym == coinAcronym && keys.contains(summary.monthKey) ) summary.monthKey: summary,
    };

    final missing = keys.where((key) => !byMonth.containsKey(key)).toList();
    if ( missing.isEmpty ) {
      return right(keys.map((key) => byMonth[key]).whereType<MonthlySummaryEntity>().toList());
    }

    final responses = await Future.wait(missing.map((key) => _categoryRepo.getUserCategories(monthKey: key)));

    Failure? failure;
    final List<Future<({MonthlySummaryEntity summary, bool isCacheable})>> pending = [];
    for ( int i = 0; i < missing.length; i++ ) {
      responses[i].fold(
        ( error ) => failure ??= error,
        ( categories ) => pending.add(_pastMonth(missing[i], categories, coinAcronym)),
      );
    }

    final Set<String> notCacheable = {};
    for ( final result in await Future.wait(pending) ) {
      byMonth[result.summary.monthKey] = result.summary;
      if ( !result.isCacheable ) {
        notCacheable.add(result.summary.monthKey);
      }
    }

    // The months that were read are kept even when another one failed.
    final summaries = keys.map((key) => byMonth[key]).whereType<MonthlySummaryEntity>().toList();
    await _summaryRepo.saveSummaries(summaries.where((summary) => !notCacheable.contains(summary.monthKey)).toList());

    final error = failure;
    if ( error != null ) {
      return left(error);
    }

    return right(summaries);
  }

  Future<({MonthlySummaryEntity summary, bool isCacheable})> _pastMonth( String monthKey, List<CategoryEntity> categories, String coinAcronym ) async {
    final pairs = {
      for ( final category in categories )
        if ( category.hasOwnCoin && ( category.coinAcronym ?? "" ).trim() != coinAcronym.trim() )
          ExchangeRateEntity.pairOf(category.coinAcronym ?? "", coinAcronym),
    };

    if ( pairs.isEmpty ) {
      final totals = _financialHealthUseCase.categoryTotals(categories, userCoinAcronym: coinAcronym);
      return ( summary: _summary(monthKey, totals, coinAcronym), isCacheable: true );
    }

    final response = await _quoteUseCase.getMonthClosingRates(pairs.toList(), monthKey: monthKey);
    final rates = response.toNullable();
    final totals = _financialHealthUseCase.categoryTotals(
      categories,
      userCoinAcronym: coinAcronym,
      quotes: QuoteSnapshot(rates: rates ?? const []),
    );

    return ( summary: _summary(monthKey, totals, coinAcronym), isCacheable: rates != null );
  }

  MonthlySummaryEntity _summary( String monthKey, CategoryTotals totals, String coinAcronym ) {
    return MonthlySummaryEntity(
      monthKey: monthKey,
      revenue: totals.revenue,
      essentialSpent: totals.essentialSpent,
      nonEssentialSpent: totals.nonEssentialSpent,
      coinAcronym: coinAcronym,
      exchangeRates: totals.usedRates,
      isPartial: totals.isPartial,
    );
  }
}
