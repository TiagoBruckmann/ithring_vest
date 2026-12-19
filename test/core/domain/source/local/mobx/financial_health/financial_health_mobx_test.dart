import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/domain_mocks.dart';
import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/analysis_fixtures.dart';
import '../../../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

void main() {
  const currentMonthKey = "2026-11";
  final now = DateTime(2026, 11, 19, 10);
  const aggregator = AccountAggregator();

  late MockAccountUseCase accountUseCase;
  late MockCardUseCase cardUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockGoalUseCase goalUseCase;
  late MockAnalysisUseCase analysisUseCase;
  late MockFinancialHealthHistoryUseCase historyUseCase;
  late QuoteMobx quoteMobx;
  late AccountMobx accountMobx;
  late CardMobx cardMobx;
  late CategoryMobx categoryMobx;
  late GoalMobx goalMobx;
  late FinancialHealthMobx store;

  /// Evaluations sent to `saveCurrentMonth`, in order.
  late List<FinancialHealthEvaluationEntity> saved;

  void stubAccounts( List<AccountEntity> accounts ) {
    when(accountUseCase.getUserAccounts).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
  }

  void stubPastMonths( Either<Failure, List<MonthlySummaryEntity>> response ) {
    when(() => analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) async => response);
  }

  void stubHistory( Either<Failure, List<FinancialHealthRecordEntity>> response ) {
    when(historyUseCase.getHistory).thenAnswer((_) async => response);
  }

  /// Loads the stores the evaluation depends on (accounts, categories, cards and goals).
  Future<void> loadStores() async {
    await Future.wait([
      accountMobx.getAccounts(forceRefresh: true),
      categoryMobx.getCategories(forceRefresh: true),
      cardMobx.getCards(forceRefresh: true),
      goalMobx.getGoals(forceRefresh: true),
    ]);
  }

  setUpAll( () {
    registerFallbackValue(buildEvaluation());
  } );

  setUp( () {
    accountUseCase = MockAccountUseCase();
    stubAccounts([buildAccount(amount: 500000)]);
    cardUseCase = MockCardUseCase();
    when(cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[]));
    categoryUseCase = MockCategoryUseCase();
    when(() => categoryUseCase.currentMonthKey).thenReturn(currentMonthKey);
    when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(<CategoryEntity>[]));
    goalUseCase = MockGoalUseCase();
    when(goalUseCase.getGoals).thenAnswer((_) async => right(<GoalEntity>[]));
    analysisUseCase = MockAnalysisUseCase();
    stubPastMonths(right([buildSummary("2026-10")]));
    historyUseCase = MockFinancialHealthHistoryUseCase();
    when(() => historyUseCase.currentMonthKey).thenReturn(currentMonthKey);
    when(historyUseCase.now).thenReturn(now);
    stubHistory(right(const []));
    saved = [];
    when(() => historyUseCase.saveCurrentMonth(any())).thenAnswer((invocation) async {
      final evaluation = invocation.positionalArguments.first as FinancialHealthEvaluationEntity;
      saved.add(evaluation);
      return right(FinancialHealthRecordEntity(monthKey: currentMonthKey, evaluation: evaluation));
    });

    quoteMobx = buildQuoteMobx();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
    cardMobx = CardMobx(cardUseCase, accountMobx);
    categoryMobx = CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), quoteMobx);
    goalMobx = GoalMobx(goalUseCase);
    store = FinancialHealthMobx(accountMobx, cardMobx, categoryMobx, goalMobx, quoteMobx, analysisUseCase, historyUseCase);
  } );

  group( 'FinancialHealthMobx before the load', () {
    test( 'should not be ready nor have an evaluation', () {
      // Assert
      expect(store.isReady, isFalse);
      expect(store.evaluation, isNull);
      expect(store.progress, isEmpty);
      expect(store.user, UserEntity.empty());
    } );

    test( 'should not be ready until every store the evaluation uses is loaded', () async {
      // Arrange: only the goals are missing.
      await Future.wait([
        accountMobx.getAccounts(),
        categoryMobx.getCategories(),
        cardMobx.getCards(),
      ]);

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.isLoaded, isTrue);
      expect(store.isReady, isFalse);
      expect(store.evaluation, isNull);
      // Nothing to save without an evaluation.
      verifyNever(() => historyUseCase.saveCurrentMonth(any()));
    } );
  } );

  group( 'FinancialHealthMobx.load', () {
    test( 'should load the complete months and the history of the user currency', () async {
      // Arrange
      await loadStores();
      final history = [buildHealthRecord("2026-08")];
      stubHistory(right(history));

      // Act
      await store.load(user: buildUser());

      // Assert
      verify(() => analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(1);
      verify(historyUseCase.getHistory).called(1);
      expect(store.user, buildUser());
      expect(store.completedMonths, [buildSummary("2026-10")]);
      expect(store.isLoaded, isTrue);
      expect(store.isHistoryLoaded, isTrue);
      expect(store.loadResult, isNull);
      expect(store.history.first, history.first);
    } );

    test( 'should calculate the evaluation in the user currency at the clock time', () async {
      // Arrange
      await loadStores();

      // Act
      await store.load(user: buildUser());

      // Assert
      final evaluation = store.evaluation;
      expect(store.isReady, isTrue);
      expect(evaluation, isNotNull);
      expect(evaluation?.coinAcronym, "BRL");
      expect(evaluation?.evaluatedAt, now);
      expect(evaluation?.matrixVersion, FinancialHealthMatrix.version);
      // Net worth = the BRL account (R$ 5.000,00).
      expect(evaluation?.netWorth, 500000);
    } );

    test( 'should save the evaluation of the current month and keep it in the history', () async {
      // Arrange
      await loadStores();
      stubHistory(right([buildHealthRecord("2026-08")]));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(saved, [store.evaluation]);
      expect(store.history.map((record) => record.monthKey), ["2026-08", currentMonthKey]);
      expect(store.history.last.evaluation, store.evaluation);
    } );

    test( 'should not save again when the evaluation did not change', () async {
      // Arrange
      await loadStores();
      await store.load(user: buildUser());

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(saved, hasLength(1));
      // The history is read once per session; the complete months on every load.
      verify(historyUseCase.getHistory).called(1);
      verify(() => analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(2);
    } );

    test( 'should not save when the history already has the same evaluation of the current month', () async {
      // Arrange: the evaluation saved by a previous session.
      await loadStores();
      await store.load(user: buildUser());
      final previous = saved.single;
      store.reset();
      saved.clear();
      stubHistory(right([FinancialHealthRecordEntity(monthKey: currentMonthKey, evaluation: previous)]));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(saved, isEmpty);
      expect(store.history.single.evaluation, previous);
    } );

    test( 'should save again (overwriting the month) when the evaluation changes', () async {
      // Arrange
      await loadStores();
      await store.load(user: buildUser());
      stubAccounts([buildAccount(amount: 900000)]);
      await accountMobx.getAccounts(forceRefresh: true);

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(saved, hasLength(2));
      expect(saved.last.netWorth, 900000);
      expect(store.history.where((record) => record.monthKey == currentMonthKey), hasLength(1));
      expect(store.history.single.evaluation.netWorth, 900000);
    } );

    test( 'should save when the saved evaluation has other pillars', () async {
      // Arrange: same score, confidence, version and net worth, but other pillar results.
      await loadStores();
      await store.load(user: buildUser());
      final current = saved.single;
      final different = FinancialHealthEvaluationEntity(
        score: current.score,
        level: current.level,
        isComplete: current.isComplete,
        dataConfidence: current.dataConfidence,
        pillars: [
          for ( final pillar in current.pillars ) buildPillar(pillar: pillar.pillar, score: 1, weight: pillar.weight),
        ],
        netWorth: current.netWorth,
        coinAcronym: current.coinAcronym,
        evaluatedAt: current.evaluatedAt,
        matrixVersion: current.matrixVersion,
      );
      store.reset();
      saved.clear();
      stubHistory(right([FinancialHealthRecordEntity(monthKey: currentMonthKey, evaluation: different)]));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(saved, [current]);
    } );

    test( 'should keep the history when saving the current month fails', () async {
      // Arrange
      await loadStores();
      final history = [buildHealthRecord("2026-08")];
      stubHistory(right(history));
      when(() => historyUseCase.saveCurrentMonth(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.history, history);
      // A failed save does not affect the screen.
      expect(store.loadResult, isNull);
      expect(store.evaluation, isNotNull);
    } );

    test( 'should reload the history when forced', () async {
      // Arrange
      await loadStores();
      await store.load(user: buildUser());

      // Act
      await store.load(user: buildUser(), forceRefresh: true);

      // Assert
      verify(historyUseCase.getHistory).called(2);
    } );

    test( 'should share the load in progress, keeping the latest user', () async {
      // Arrange
      await loadStores();
      final completer = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      when(() => analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) => completer.future);

      // Act
      final first = store.load(user: buildUser());
      final second = store.load(user: buildUser(id: "other"));
      completer.complete(right(const []));
      await Future.wait([first, second]);

      // Assert
      verify(() => analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(1);
      expect(store.user.id, "other");
      expect(store.isLoaded, isTrue);
    } );

    test( 'should start a new load when forced while another is in progress', () async {
      // Arrange
      await loadStores();
      final first = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      final second = Completer<Either<Failure, List<MonthlySummaryEntity>>>();
      final responses = [first, second];
      when(() => analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).thenAnswer((_) => responses.removeAt(0).future);

      // Act
      final firstLoad = store.load(user: buildUser());
      final secondLoad = store.load(user: buildUser(), forceRefresh: true);
      second.complete(right([buildSummary("2026-10")]));
      await secondLoad;
      first.complete(right([buildSummary("2026-09")]));
      await firstLoad;

      // Assert
      verify(() => analysisUseCase.getPastMonths(coinAcronym: "BRL")).called(2);
      expect(store.isLoaded, isTrue);
    } );

    test( 'should expose the failure of the complete months and not save', () async {
      // Arrange
      await loadStores();
      stubPastMonths(left(ServerFailure("toast.error.server")));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.loadResult, isA<StoreFailure>());
      expect(store.loadResult?.message, "toast.error.server");
      expect(store.isLoaded, isFalse);
      expect(store.isHistoryLoaded, isFalse);
      expect(store.evaluation, isNull);
      verifyNever(() => historyUseCase.saveCurrentMonth(any()));
    } );

    test( 'should expose the failure of the history', () async {
      // Arrange
      await loadStores();
      stubHistory(left(UnauthorizedFailure("toast.error.fail_get_user")));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.loadResult?.message, "toast.error.fail_get_user");
      expect(store.isLoaded, isFalse);
      expect(store.completedMonths, isEmpty);
    } );

    test( 'should clear the failure after a successful retry', () async {
      // Arrange
      await loadStores();
      stubPastMonths(left(ServerFailure("toast.error.server")));
      await store.load(user: buildUser());
      stubPastMonths(right(const []));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.loadResult, isNull);
      expect(store.isLoaded, isTrue);
    } );
  } );

  group( 'FinancialHealthMobx.progress', () {
    test( 'should list the saved months and the current evaluation in place of the current month', () async {
      // Arrange
      await loadStores();
      final stale = buildHealthRecord(currentMonthKey, evaluation: buildEvaluation(score: 10, netWorth: 1));
      stubHistory(right([buildHealthRecord("2026-09"), buildHealthRecord("2026-10"), stale]));
      // Keep the stale record in the history (the save fails) to check it is replaced.
      when(() => historyUseCase.saveCurrentMonth(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.load(user: buildUser());

      // Assert
      final progress = store.progress;
      expect(store.history, contains(stale));
      expect(progress.map((record) => record.monthKey), ["2026-09", "2026-10", currentMonthKey]);
      expect(progress.last.evaluation, store.evaluation);
    } );

    test( 'should list only the saved months while there is no evaluation', () async {
      // Arrange: the stores are not loaded, so there is no evaluation.
      stubHistory(right([buildHealthRecord("2026-10")]));

      // Act
      await store.load(user: buildUser());

      // Assert
      expect(store.evaluation, isNull);
      expect(store.progress.map((record) => record.monthKey), ["2026-10"]);
    } );
  } );

  group( 'FinancialHealthMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      // Arrange
      await loadStores();
      await store.load(user: buildUser());

      // Act
      store.reset();

      // Assert
      expect(store.user, UserEntity.empty());
      expect(store.completedMonths, isEmpty);
      expect(store.history, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.isHistoryLoaded, isFalse);
      expect(store.loadResult, isNull);
      expect(store.evaluation, isNull);
    } );

    test( 'should read the history again after the reset', () async {
      // Arrange
      await loadStores();
      await store.load(user: buildUser());
      store.reset();

      // Act
      await store.load(user: buildUser());

      // Assert
      verify(historyUseCase.getHistory).called(2);
    } );
  } );
}
