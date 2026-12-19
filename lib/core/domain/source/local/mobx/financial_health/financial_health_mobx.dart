import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_input_builder.dart';
import 'package:mobx/mobx.dart';

part 'financial_health_mobx.g.dart';

/// Financial health of the user (docs/financial-health-engine.md).
///
/// The evaluation is `@computed` from the data already in memory (accounts, cards, categories,
/// goals and quotations) plus the complete months of the analysis cache and the history of the
/// evaluations. After each load, the evaluation of the current month is saved in the history
/// (past months are never rewritten).
@lazySingleton
class FinancialHealthMobx extends _FinancialHealthMobx with _$FinancialHealthMobx {
  FinancialHealthMobx( super.accountMobx, super.cardMobx, super.categoryMobx, super.goalMobx, super.quoteMobx, super.analysisUseCase, super.historyUseCase );
}

abstract class _FinancialHealthMobx with Store {

  final AccountMobx _accountMobx;
  final CardMobx _cardMobx;
  final CategoryMobx _categoryMobx;
  final GoalMobx _goalMobx;
  final QuoteMobx _quoteMobx;
  final AnalysisUseCase _analysisUseCase;
  final FinancialHealthHistoryUseCase _historyUseCase;

  _FinancialHealthMobx( this._accountMobx, this._cardMobx, this._categoryMobx, this._goalMobx, this._quoteMobx, this._analysisUseCase, this._historyUseCase );

  @observable
  UserEntity user = UserEntity.empty();

  @observable
  List<MonthlySummaryEntity> completedMonths = const [];

  @observable
  List<FinancialHealthRecordEntity> history = const [];

  @observable
  bool isLoaded = false;

  @observable
  bool isHistoryLoaded = false;

  /// Failure of the last load, shown by the pages (with a retry).
  @observable
  StoreResult? loadResult;

  Future<void>? _request;

  @computed
  bool get isReady => isLoaded && _accountMobx.isLoaded && _categoryMobx.isLoaded && _cardMobx.isLoaded && _goalMobx.isLoaded;

  /// Calculated in the app whenever the user data changes; null until the data is loaded.
  @computed
  FinancialHealthEvaluationEntity? get evaluation {
    if ( !isReady ) {
      return null;
    }

    final input = FinancialHealthInputBuilder.build(
      userCoinAcronym: user.coinAcronym,
      reserveMonths: user.settings.qtdMonthsEmergencyReserve,
      currentMonthKey: _historyUseCase.currentMonthKey,
      accounts: _accountMobx.accountList.toList(),
      cards: _cardMobx.cardsList.toList(),
      goals: _goalMobx.goals.toList(),
      completedMonths: completedMonths,
      currentEssentialSpent: _categoryMobx.totals.essentialSpent,
      history: history,
      quotes: _quoteMobx.snapshot,
    );

    return FinancialHealthCalculator.evaluate(input, evaluatedAt: _historyUseCase.now(), coinAcronym: user.coinAcronym);
  }

  /// Evaluations of the last months for the progress chart, oldest first: the persisted ones and
  /// the current evaluation in place of the current month.
  @computed
  List<FinancialHealthRecordEntity> get progress {
    final currentMonthKey = _historyUseCase.currentMonthKey;
    final current = evaluation;
    return [
      ...history.where((record) => record.monthKey != currentMonthKey),
      if ( current != null ) FinancialHealthRecordEntity(monthKey: currentMonthKey, evaluation: current),
    ];
  }

  /// Loads the complete months (local cache, Firestore only for the missing ones) and the history
  /// (once per session), then saves the evaluation of the current month.
  @action
  Future<void> load({ required UserEntity user, bool forceRefresh = false }) async {
    this.user = user;
    final pending = _request;
    if ( pending != null && !forceRefresh ) {
      return pending;
    }

    final request = _fetch(forceRefresh: forceRefresh);
    _request = request;
    try {
      await request;
    } finally {
      if ( identical(_request, request) ) {
        _request = null;
      }
    }
  }

  @action
  Future<void> _fetch({ required bool forceRefresh }) async {
    final loadHistory = !isHistoryLoaded || forceRefresh;
    final ( monthsResponse, historyResponse ) = await (
      _analysisUseCase.getPastMonths(coinAcronym: user.coinAcronym),
      _loadHistory(loadHistory),
    ).wait;

    final failure = monthsResponse.getLeft().toNullable() ?? historyResponse?.getLeft().toNullable();
    if ( failure != null ) {
      loadResult = StoreFailure(failure.message);
      return;
    }

    completedMonths = monthsResponse.getOrElse(( _ ) => const []);
    final records = historyResponse?.toNullable();
    if ( records != null ) {
      history = records;
      isHistoryLoaded = true;
    }

    loadResult = null;
    isLoaded = true;
    await _saveCurrentMonth();
  }

  Future<Either<Failure, List<FinancialHealthRecordEntity>>?> _loadHistory( bool shouldLoad ) async {
    return shouldLoad ? _historyUseCase.getHistory() : null;
  }

  /// Saves the current evaluation when it differs from the saved one. A failure is already
  /// reported by the data source and does not affect the screen (it is tried again next load).
  @action
  Future<void> _saveCurrentMonth() async {
    final current = evaluation;
    if ( current == null ) {
      return;
    }

    final currentMonthKey = _historyUseCase.currentMonthKey;
    final saved = history.where((record) => record.monthKey == currentMonthKey).firstOrNull;
    if ( saved != null && _isSameResult(saved.evaluation, current) ) {
      return;
    }

    final response = await _historyUseCase.saveCurrentMonth(current);
    final record = response.toNullable();
    if ( record != null ) {
      history = [
        ...history.where((item) => item.monthKey != currentMonthKey),
        record,
      ];
    }
  }

  bool _isSameResult( FinancialHealthEvaluationEntity saved, FinancialHealthEvaluationEntity current ) {
    return saved.score == current.score
        && saved.dataConfidence == current.dataConfidence
        && saved.matrixVersion == current.matrixVersion
        && saved.netWorth == current.netWorth
        && saved.pillars.length == current.pillars.length
        && [
          for ( int i = 0; i < saved.pillars.length; i++ ) saved.pillars[i] == current.pillars[i],
        ].every((isEqual) => isEqual);
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    user = UserEntity.empty();
    completedMonths = const [];
    history = const [];
    isLoaded = false;
    isHistoryLoaded = false;
    loadResult = null;
    _request = null;
  }

}
