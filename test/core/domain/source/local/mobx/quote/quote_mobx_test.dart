import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

/// Clock that the test moves forward.
class _MutableClock extends AppClock {
  _MutableClock( this.value );

  DateTime value;

  void advance( Duration duration ) => value = value.add(duration);

  @override
  DateTime now() => value;
}

void main() {
  late MockQuoteRepo repo;
  late _MutableClock clock;
  late QuoteMobx store;

  final start = DateTime(2026, 11, 19, 12, 30);

  /// Same as the private `_QuoteMobx.ttl` (not visible outside the library).
  const ttl = Duration(hours: 1);
  final usdAccounts = [buildAccount(id: "main"), buildAccount(id: "usd", coin: usd)];

  Future<void> load({ List<AccountEntity>? accounts, bool isRefresh = false }) {
    return store.loadQuotes(accounts: accounts ?? usdAccounts, categories: const [], userCoinAcronym: "BRL", isRefresh: isRefresh);
  }

  void stubRates( Either<Failure, List<ExchangeRateEntity>> response ) {
    when(repo.getAvailablePairs).thenAnswer((_) async => right(testAvailablePairs));
    when(() => repo.getLastRates(any())).thenAnswer((_) async => response);
  }

  setUp( () {
    Session.user = buildUser();
    repo = MockQuoteRepo();
    clock = _MutableClock(start);
    store = buildQuoteMobx(repo: repo, clock: clock);
    stubRates(right([buildRate("USD", "BRL", "5.25")]));
  } );

  group( 'QuoteMobx initial state', () {
    test( 'should start without quotations', () {
      // Assert
      expect(store.snapshot, const QuoteSnapshot.empty());
      expect(store.updatedAt, isNull);
      expect(store.isLoading, isFalse);
      expect(store.hasFailed, isFalse);
    } );
  } );

  group( 'QuoteMobx.loadQuotes', () {
    test( 'should fetch the quotations the first time', () async {
      // Act
      await load();

      // Assert
      verify(() => repo.getLastRates(["USD-BRL"])).called(1);
      expect(store.snapshot.rate("USD", "BRL"), buildRate("USD", "BRL", "5.25"));
      expect(store.updatedAt, start.toUtc());
      expect(store.isLoading, isFalse);
      expect(store.hasFailed, isFalse);
    } );

    test( 'should not fetch when nothing needs a quotation', () async {
      // Act
      await load(accounts: [buildAccount()]);

      // Assert
      verifyZeroInteractions(repo);
      expect(store.snapshot.isEmpty, isTrue);
    } );

    test( 'should not fetch again inside the TTL with the same request', () async {
      // Arrange
      await load();
      clock.advance(const Duration(minutes: 59));

      // Act
      await load();
      await load(isRefresh: true);

      // Assert
      verify(() => repo.getLastRates(any())).called(1);
    } );

    test( 'should fetch again inside the TTL when the request has a new pair', () async {
      // Arrange
      await load();

      // Act
      await load(accounts: [...usdAccounts, buildAccount(id: "jpy", coin: jpy)]);

      // Assert
      verify(() => repo.getLastRates(["USD-BRL"])).called(1);
      verify(() => repo.getLastRates(any(that: unorderedEquals(["USD-BRL", "JPY-BRL"])))).called(1);
    } );

    test( 'should not fetch inside the TTL for a request covered by the last one', () async {
      // Arrange
      await load(accounts: [...usdAccounts, buildAccount(id: "jpy", coin: jpy)]);

      // Act
      await load();

      // Assert
      verify(() => repo.getLastRates(any())).called(1);
    } );

    test( 'should fetch again once the TTL expired', () async {
      // Arrange
      await load();
      clock.advance(ttl);
      stubRates(right([buildRate("USD", "BRL", "5.30")]));

      // Act
      await load();

      // Assert
      verify(() => repo.getLastRates(any())).called(2);
      expect(store.snapshot.rate("USD", "BRL"), buildRate("USD", "BRL", "5.30"));
      expect(store.updatedAt, start.add(ttl).toUtc());
    } );

    test( 'should flag the failure and keep the previous quotations', () async {
      // Arrange
      await load();
      final previous = store.snapshot;
      clock.advance(ttl);
      stubRates(left(ServerFailure("toast.error.quote_unavailable")));

      // Act
      await load();

      // Assert
      expect(store.hasFailed, isTrue);
      expect(store.snapshot, previous);
      expect(store.updatedAt, start.toUtc());
      expect(store.isLoading, isFalse);
    } );

    test( 'should flag the failure without quotations when the first attempt fails', () async {
      // Arrange
      stubRates(left(UnauthorizedFailure("toast.error.quote_unavailable")));

      // Act
      await load();

      // Assert
      expect(store.hasFailed, isTrue);
      expect(store.snapshot.isEmpty, isTrue);
      expect(store.updatedAt, isNull);
    } );

    test( 'should retry a failure right away on refresh', () async {
      // Arrange
      stubRates(left(ServerFailure("toast.error.quote_unavailable")));
      await load();
      stubRates(right([buildRate("USD", "BRL", "5.25")]));

      // Act
      await load(isRefresh: true);

      // Assert
      verify(() => repo.getLastRates(any())).called(2);
      expect(store.hasFailed, isFalse);
      expect(store.snapshot.isEmpty, isFalse);
    } );

    test( 'should wait the TTL to retry a failure without refresh', () async {
      // Arrange
      stubRates(left(ServerFailure("toast.error.quote_unavailable")));
      await load();

      // Act
      clock.advance(const Duration(minutes: 30));
      await load();
      clock.advance(const Duration(minutes: 30));
      await load();

      // Assert
      verify(() => repo.getLastRates(any())).called(2);
    } );

    test( 'should share the same fetch between concurrent calls', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<ExchangeRateEntity>>>();
      when(() => repo.getLastRates(any())).thenAnswer((_) => completer.future);

      // Act
      final first = load();
      final second = load(isRefresh: true);
      final third = load(accounts: [buildAccount(id: "jpy", coin: jpy)]);
      expect(store.isLoading, isTrue);
      completer.complete(right([buildRate("USD", "BRL", "5.25")]));
      await Future.wait([first, second, third]);

      // Assert
      verify(() => repo.getLastRates(any())).called(1);
      expect(store.isLoading, isFalse);
    } );

    test( 'should fetch again after a concurrent fetch completed', () async {
      // Arrange
      await Future.wait([load(), load()]);

      // Act
      await load(accounts: [buildAccount(id: "jpy", coin: jpy)]);

      // Assert
      verify(() => repo.getLastRates(any())).called(2);
    } );
  } );

  group( 'QuoteMobx.reset', () {
    test( 'should clear everything and fetch again on the next load', () async {
      // Arrange
      stubRates(left(ServerFailure("toast.error.quote_unavailable")));
      await load();
      stubRates(right([buildRate("USD", "BRL", "5.25")]));

      // Act
      store.reset();

      // Assert
      expect(store.snapshot, const QuoteSnapshot.empty());
      expect(store.hasFailed, isFalse);
      expect(store.isLoading, isFalse);

      await load();
      verify(() => repo.getLastRates(any())).called(2);
      expect(store.snapshot.isEmpty, isFalse);
    } );
  } );
}
