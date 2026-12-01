import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:mobx/mobx.dart';

part 'quote_mobx.g.dart';

/// Quotations of the session, kept only in memory.
///
/// They are fetched when the user data is loaded and reused for [ttl]: opening a page never
/// fetches them again, and a refresh fetches only after the [ttl] (or when new currencies
/// appear). Without quotations (failure, plan without the module) nothing is converted and the
/// currencies are shown apart, as before.
@lazySingleton
class QuoteMobx extends _QuoteMobx with _$QuoteMobx {
  QuoteMobx( super.quoteUseCase, super.clock );
}

abstract class _QuoteMobx with Store {

  final QuoteUseCase _quoteUseCase;
  final AppClock _clock;

  _QuoteMobx( this._quoteUseCase, this._clock );

  static const Duration ttl = Duration(hours: 1);

  @observable
  QuoteSnapshot snapshot = const QuoteSnapshot.empty();

  @observable
  bool isLoading = false;

  /// True when the last attempt failed (the previous quotations, if any, are kept).
  @observable
  bool hasFailed = false;

  QuoteRequest _lastRequest = const QuoteRequest();
  DateTime? _lastAttemptAt;
  Future<void>? _pending;

  @computed
  DateTime? get updatedAt => snapshot.updatedAt;

  /// Fetches the quotations needed by [accounts] (flat) and [categories], unless the last
  /// attempt is younger than [ttl] and already covered them. [isRefresh] (pull-to-refresh)
  /// retries a failed attempt right away.
  Future<void> loadQuotes({
    required List<AccountEntity> accounts,
    required List<CategoryEntity> categories,
    required String userCoinAcronym,
    bool isRefresh = false,
  }) {
    final pending = _pending;
    if ( pending != null ) {
      return pending;
    }

    final request = _quoteUseCase.requiredQuotes(accounts: accounts, categories: categories, userCoinAcronym: userCoinAcronym);
    if ( !_shouldFetch(request, isRefresh: isRefresh) ) {
      return Future.value();
    }

    final future = _fetch(request);
    _pending = future;
    return future.whenComplete(() => _pending = null);
  }

  bool _shouldFetch( QuoteRequest request, { required bool isRefresh } ) {
    if ( request.isEmpty ) {
      return false;
    }

    final lastAttemptAt = _lastAttemptAt;
    if ( lastAttemptAt == null || !_lastRequest.covers(request) ) {
      return true;
    }

    if ( hasFailed && isRefresh ) {
      return true;
    }

    return _clock.now().difference(lastAttemptAt) >= ttl;
  }

  @action
  Future<void> _fetch( QuoteRequest request ) async {
    isLoading = true;
    final now = _clock.now();
    final response = await _quoteUseCase.getQuotes(request, now: now);
    _applyResponse(request, now, response.toNullable());
  }

  @action
  void _applyResponse( QuoteRequest request, DateTime attemptAt, QuoteSnapshot? result ) {
    _lastRequest = request;
    _lastAttemptAt = attemptAt;
    isLoading = false;

    if ( result == null ) {
      hasFailed = true;
      return;
    }

    hasFailed = false;
    snapshot = result;
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    snapshot = const QuoteSnapshot.empty();
    isLoading = false;
    hasFailed = false;
    _lastRequest = const QuoteRequest();
    _lastAttemptAt = null;
    _pending = null;
  }

}
