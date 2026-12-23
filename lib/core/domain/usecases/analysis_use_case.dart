import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/data/repositories/release_repo.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/investment_totals.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';

/// Monthly totals shown by the analysis (current month and the previous ones).
///
/// Past months are kept in a local cache: their categories and investments only change when a
/// release is created with a date in that month, which invalidates the month
/// ([ReleaseUseCase.createRelease]). So each past month is read from Firestore once (e.g. when the
/// month turns), never on every opening. The current month is never cached; its categories come
/// from the ones already loaded (`CategoryMobx`) and its investments are read on every load.
///
/// Categories and investments in other currencies are converted by the closing rate of their
/// month (last business day with a quotation), kept with the summary. If that rate cannot be
/// fetched, the month is shown without them and is not cached, so it is tried again later.
@injectable
class AnalysisUseCase {
  final CategoryRepo _categoryRepo;
  final ReleaseRepo _releaseRepo;
  final MonthlySummaryRepo _summaryRepo;
  final FinancialHealthUseCase _financialHealthUseCase;
  final QuoteUseCase _quoteUseCase;
  final AppClock _clock;
  AnalysisUseCase( this._categoryRepo, this._releaseRepo, this._summaryRepo, this._financialHealthUseCase, this._quoteUseCase, this._clock );

  /// Months shown by the analysis, including the current one.
  static const int monthsCount = 6;

  /// Complete months kept in the cache: the financial health needs 6 of them (income
  /// stability), one more than the analysis shows.
  static const int completedMonthsCount = 6;

  String get currentMonthKey => ReleaseEntity.monthKeyOf(_clock.now());

  /// Keys (yyyy-MM, local) of the complete months before the current one, oldest first.
  List<String> get pastMonthKeys {
    final now = _clock.now();
    return [
      for ( int i = completedMonthsCount; i > 0; i-- )
        ReleaseEntity.monthKeyOf(DateTime(now.year, now.month - i)),
    ];
  }

  /// Past months shown by the analysis (the last ones of [pastMonthKeys]).
  List<String> get analysisMonthKeys {
    final keys = pastMonthKeys;
    return keys.sublist(keys.length - ( monthsCount - 1 ));
  }

  /// Investment releases of the current month (converted when shown, see [currentMonth]).
  Future<Either<Failure, List<ReleaseEntity>>> getCurrentMonthInvestments() async {
    return _releaseRepo.getMonthInvestments(currentMonthKey);
  }

  /// Summary of the current month from its categories [totals] and its [investments], converted
  /// by the quotations of the moment ([quotes]). Null [investments] could not be loaded.
  MonthlySummaryEntity currentMonth(
    CategoryTotals totals, {
    required String coinAcronym,
    List<ReleaseEntity>? investments = const [],
    QuoteSnapshot quotes = const QuoteSnapshot.empty(),
  }) {
    final invested = investmentTotals(investments ?? const [], userCoinAcronym: coinAcronym, quotes: quotes);
    return _summary(currentMonthKey, totals, invested, coinAcronym, isInvestmentsMissing: investments == null);
  }

  /// Net value of the [releases] (purchases minus sales, never negative) in the user's currency.
  /// Releases in other currencies that [quotes] cannot convert are left out
  /// ([InvestmentTotals.isPartial]).
  InvestmentTotals investmentTotals( List<ReleaseEntity> releases, { required String userCoinAcronym, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    int invested = 0;
    bool isPartial = false;
    final Map<String, ExchangeRateEntity> usedRates = {};

    for ( final release in releases ) {
      final value = quotes.convert(release.investedAmount, from: release.coin.acronym, to: userCoinAcronym);
      if ( value == null ) {
        isPartial = true;
        continue;
      }

      final rate = quotes.rate(release.coin.acronym, userCoinAcronym);
      if ( rate != null ) {
        usedRates[rate.pair] = rate;
      }

      invested += value;
    }

    return InvestmentTotals(
      invested: ( invested > 0 ) ? invested : 0,
      usedRates: usedRates.values.toList(),
      isPartial: isPartial,
    );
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

    final ( categoryResponses, investmentResponses, releaseResponses ) = await (
      Future.wait(missing.map((key) => _categoryRepo.getUserCategories(monthKey: key))),
      Future.wait(missing.map(_releaseRepo.getMonthInvestments)),
      Future.wait(missing.map((key) => _releaseRepo.getMonthReleases(monthKey: key, limit: 1))),
    ).wait;

    Failure? failure;
    final List<Future<({MonthlySummaryEntity summary, bool isCacheable})>> pending = [];
    for ( int i = 0; i < missing.length; i++ ) {
      final categories = categoryResponses[i].fold(( error ) {
        failure ??= error;
        return null;
      }, ( value ) => value);
      final investments = investmentResponses[i].fold(( error ) {
        failure ??= error;
        return null;
      }, ( value ) => value);

      final releases = releaseResponses[i].fold(( error ) {
        failure ??= error;
        return null;
      }, ( value ) => value);

      if ( categories != null && investments != null && releases != null ) {
        pending.add(_pastMonth(missing[i], categories, investments, coinAcronym, hasReleases: releases.isNotEmpty));
      }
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

  Future<({MonthlySummaryEntity summary, bool isCacheable})> _pastMonth(
    String monthKey,
    List<CategoryEntity> categories,
    List<ReleaseEntity> investments,
    String coinAcronym, {
    required bool hasReleases,
  }) async {
    final pairs = {
      for ( final category in categories )
        if ( category.hasOwnCoin && ( category.coinAcronym ?? "" ).trim() != coinAcronym.trim() )
          ExchangeRateEntity.pairOf(category.coinAcronym ?? "", coinAcronym),
      for ( final release in investments )
        if ( release.coin.acronym.trim() != coinAcronym.trim() )
          ExchangeRateEntity.pairOf(release.coin.acronym, coinAcronym),
    };

    if ( pairs.isEmpty ) {
      final totals = _financialHealthUseCase.categoryTotals(categories, userCoinAcronym: coinAcronym);
      final invested = investmentTotals(investments, userCoinAcronym: coinAcronym);
      return ( summary: _summary(monthKey, totals, invested, coinAcronym, hasReleases: hasReleases), isCacheable: true );
    }

    final response = await _quoteUseCase.getMonthClosingRates(pairs.toList(), monthKey: monthKey);
    final rates = response.toNullable();
    final quotes = QuoteSnapshot(rates: rates ?? const []);
    final totals = _financialHealthUseCase.categoryTotals(categories, userCoinAcronym: coinAcronym, quotes: quotes);
    final invested = investmentTotals(investments, userCoinAcronym: coinAcronym, quotes: quotes);

    return ( summary: _summary(monthKey, totals, invested, coinAcronym, hasReleases: hasReleases), isCacheable: rates != null );
  }

  MonthlySummaryEntity _summary( String monthKey, CategoryTotals totals, InvestmentTotals invested, String coinAcronym, { bool hasReleases = false, bool isInvestmentsMissing = false }) {
    final rates = {
      for ( final rate in [ ...totals.usedRates, ...invested.usedRates ] ) rate.pair: rate,
    };

    return MonthlySummaryEntity(
      monthKey: monthKey,
      revenue: totals.revenue,
      essentialSpent: totals.essentialSpent,
      nonEssentialSpent: totals.nonEssentialSpent,
      investments: invested.invested,
      coinAcronym: coinAcronym,
      exchangeRates: rates.values.toList(),
      isPartial: totals.isPartial || invested.isPartial,
      isInvestmentsMissing: isInvestmentsMissing,
      categoriesCount: totals.categoriesCount,
      categoriesWithLimit: totals.categoriesWithLimit,
      categoriesWithinLimit: totals.categoriesWithinLimit,
      hasReleases: hasReleases,
    );
  }
}
