import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/quote_helpers.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late MockQuoteRepo repo;
  late QuoteUseCase useCase;

  const unavailable = "toast.error.quote_unavailable";
  final now = DateTime.utc(2026, 11, 19, 15, 30);

  setUp( () {
    Session.user = buildUser();
    repo = MockQuoteRepo();
    useCase = QuoteUseCase(repo);
  } );

  group( 'QuoteUseCase.requiredQuotes', () {
    test( 'should be empty when everything is in the user currency', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [buildAccount(id: "main"), buildAccount(id: "child", father: "main")],
        categories: [buildCategory(), buildCategory(coinAcronym: "")],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.isEmpty, isTrue);
    } );

    test( 'should ask every other currency to the user currency', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [buildAccount(id: "main"), buildAccount(id: "usd", coin: usd), buildAccount(id: "jpy", coin: jpy)],
        categories: const [],
        userCoinAcronym: " BRL ",
      );

      // Assert
      expect(request.currencyPairs, {"USD-BRL", "JPY-BRL"});
      expect(request.cryptoPairs, isEmpty);
    } );

    test( 'should ask a child in another currency to the father currency', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [buildAccount(id: "father", coin: usd), buildAccount(id: "child", father: "father", coin: jpy)],
        categories: const [],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.currencyPairs, {"USD-BRL", "JPY-BRL", "JPY-USD"});
    } );

    test( 'should not ask a child to a father that is not in the list', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [buildAccount(id: "child", father: "missing", coin: usd)],
        categories: const [],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.currencyPairs, {"USD-BRL"});
    } );

    test( 'should ask the crypto price by ticker in the account currency', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [
          buildAccount(id: "btc").copyWith(cryptoTicker: " BTC "),
          buildAccount(id: "eth", coin: usd).copyWith(cryptoTicker: "ETH"),
          buildAccount(id: "blank").copyWith(cryptoTicker: " "),
        ],
        categories: const [],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.cryptoPairs, {( ticker: "BTC", coinAcronym: "BRL" ), ( ticker: "ETH", coinAcronym: "USD" )});
      expect(request.currencyPairs, {"USD-BRL"});
    } );

    test( 'should ignore accounts without currency', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [const AccountEntity.empty().copyWith(cryptoTicker: "BTC")],
        categories: const [],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.isEmpty, isTrue);
    } );

    test( 'should ask the categories with a currency of their own', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: const [],
        categories: [buildCategory(coinAcronym: "USD"), buildCategory(), buildCategory(coinAcronym: "")],
        userCoinAcronym: "BRL",
      );

      // Assert
      expect(request.currencyPairs, {"USD-BRL"});
    } );

    test( 'should ask no currency pair when the user currency is empty', () {
      // Act
      final request = useCase.requiredQuotes(
        accounts: [buildAccount(coin: usd)],
        categories: [buildCategory(coinAcronym: "USD")],
        userCoinAcronym: "",
      );

      // Assert
      expect(request.currencyPairs, isEmpty);
    } );
  } );

  group( 'QuoteUseCase.getQuotes', () {
    const btc = ( ticker: "BTC", coinAcronym: "BRL" );

    test( 'should return an empty snapshot without calling the repo for an empty request', () async {
      // Act
      final result = await useCase.getQuotes(const QuoteRequest(), now: now);

      // Assert
      expect(result.getRight().toNullable(), const QuoteSnapshot.empty());
      verifyZeroInteractions(repo);
    } );

    test( 'should fetch the rates and the crypto prices in one request, with the update time in UTC', () async {
      // Arrange
      stubQuotes(repo, rates: [buildRate("USD", "BRL", "5.25"), buildRate("BTC", "BRL", "500000")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {btc}), now: now.toLocal());

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rate("USD", "BRL"), buildRate("USD", "BRL", "5.25"));
      expect(snapshot?.rate("BTC", "BRL"), isNull);
      expect(snapshot?.cryptoPrices, [buildCryptoPrice("BTC", "BRL", "500000")]);
      expect(snapshot?.updatedAt, now);
      expect(snapshot?.updatedAt?.isUtc, isTrue);
      final asked = verify(() => repo.getLastRates(captureAny())).captured.single as List<String>;
      expect(asked, unorderedEquals(["USD-BRL", "BTC-BRL"]));
    } );

    test( 'should ask the opposite pair and invert it when only that one is quoted', () async {
      // Arrange
      stubQuotes(repo, available: {"GBP-JPY"}, rates: [buildRate("GBP", "JPY", "200")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"JPY-GBP"}), now: now);

      // Assert
      final rate = result.getRight().toNullable()?.rate("JPY", "GBP");
      expect(rate?.rateScaled, BigInt.from(500000));
      expect(rate?.quotedAt, quoteTime);
      verify(() => repo.getLastRates(["GBP-JPY"])).called(1);
    } );

    test( 'should ask a pair once when it is needed directly and inverted', () async {
      // Arrange
      stubQuotes(repo, available: {"USD-BRL"}, rates: [buildRate("USD", "BRL", "5")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL", "BRL-USD"}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rate("USD", "BRL")?.rateScaled, BigInt.from(500000000));
      expect(snapshot?.rate("BRL", "USD")?.rateScaled, BigInt.from(20000000));
      verify(() => repo.getLastRates(["USD-BRL"])).called(1);
    } );

    test( 'should leave out an inverted rate that rounds to zero', () async {
      // Arrange
      stubQuotes(repo, available: {"BTC-XYZ"}, rates: [buildRate("BTC", "XYZ", "300000000000")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"XYZ-BTC"}), now: now);

      // Assert
      expect(result.getRight().toNullable()?.rates, isEmpty);
    } );

    test( 'should never invert a crypto price (e.g. USDC is not quoted)', () async {
      // Arrange
      stubQuotes(repo, available: {"BRL-USDC"}, rates: [buildRate("BRL", "USDC", "0.18")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(cryptoPairs: {( ticker: "USDC", coinAcronym: "BRL" )}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.cryptoPrices, isEmpty);
      expect(snapshot?.updatedAt, now);
      verifyNever(() => repo.getLastRates(any()));
    } );

    test( 'should leave out the pairs the API does not quote either way', () async {
      // Arrange
      stubQuotes(repo, available: {"USD-BRL"}, rates: [buildRate("USD", "BRL", "5")]);

      // Act
      final result = await useCase.getQuotes(
        const QuoteRequest(currencyPairs: {"USD-BRL", "INR-JPY"}, cryptoPairs: {( ticker: "BTC", coinAcronym: "JPY" )}),
        now: now,
      );

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rates.map((rate) => rate.pair), ["USD-BRL"]);
      expect(snapshot?.cryptoPrices, isEmpty);
      verify(() => repo.getLastRates(["USD-BRL"])).called(1);
    } );

    test( 'should leave out a pair missing from the answer', () async {
      // Arrange
      stubQuotes(repo, rates: [buildRate("USD", "BRL", "5")]);

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL", "BRL-EUR"}, cryptoPairs: {btc}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rates.map((rate) => rate.pair), ["USD-BRL"]);
      expect(snapshot?.cryptoPrices, isEmpty);
    } );

    test( 'should fail without asking the rates when the available pairs fail', () async {
      // Arrange
      when(repo.getAvailablePairs).thenAnswer((_) async => left(ServerFailure(unavailable)));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}), now: now);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
      verifyNever(() => repo.getLastRates(any()));
    } );

    test( 'should fail with the rates failure', () async {
      // Arrange
      stubQuotes(repo, failure: UnauthorizedFailure(unavailable));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}), now: now);

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );

  group( 'QuoteUseCase.getMonthClosingRates', () {
    void stubClosing( Either<Failure, ExchangeRateEntity?> response ) {
      when(() => repo.getClosingRate(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate")))
          .thenAnswer((_) async => response);
    }

    setUp( () {
      when(repo.getAvailablePairs).thenAnswer((_) async => right(testAvailablePairs));
      stubClosing(right(buildRate("USD", "BRL", "5.70")));
    } );

    test( 'should return no rate without calling the repo when there is no pair', () async {
      // Act
      final result = await useCase.getMonthClosingRates(const [], monthKey: "2026-02");

      // Assert
      expect(result.getRight().toNullable(), isEmpty);
      verifyZeroInteractions(repo);
    } );

    test( 'should ask the whole month, from the first to the last day', () async {
      // Act
      final result = await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2026-02");

      // Assert
      expect(result.getRight().toNullable(), [buildRate("USD", "BRL", "5.70")]);
      verify(() => repo.getClosingRate("USD-BRL", startDate: "20260201", endDate: "20260228")).called(1);
    } );

    test( 'should end February on the 29th in a leap year', () async {
      // Act
      await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2028-02");

      // Assert
      verify(() => repo.getClosingRate("USD-BRL", startDate: "20280201", endDate: "20280229")).called(1);
    } );

    test( 'should ask each pair on its own, ending December on the 31st', () async {
      // Act
      await useCase.getMonthClosingRates(["USD-BRL", "EUR-BRL"], monthKey: "2025-12");

      // Assert
      verify(() => repo.getClosingRate("USD-BRL", startDate: "20251201", endDate: "20251231")).called(1);
      verify(() => repo.getClosingRate("EUR-BRL", startDate: "20251201", endDate: "20251231")).called(1);
    } );

    test( 'should invert the opposite pair when only that one is quoted', () async {
      // Arrange
      when(repo.getAvailablePairs).thenAnswer((_) async => right({"GBP-JPY"}));
      stubClosing(right(buildRate("GBP", "JPY", "200")));

      // Act
      final result = await useCase.getMonthClosingRates(["JPY-GBP"], monthKey: "2026-02");

      // Assert
      final rate = result.getRight().toNullable()?.single;
      expect(rate?.pair, "JPY-GBP");
      expect(rate?.rateScaled, BigInt.from(500000));
      verify(() => repo.getClosingRate("GBP-JPY", startDate: "20260201", endDate: "20260228")).called(1);
    } );

    test( 'should leave out a pair without rate in the month or not quoted at all', () async {
      // Arrange
      when(repo.getAvailablePairs).thenAnswer((_) async => right({"USD-BRL"}));
      stubClosing(right(null));

      // Act
      final result = await useCase.getMonthClosingRates(["USD-BRL", "INR-JPY"], monthKey: "2026-02");

      // Assert
      expect(result.getRight().toNullable(), isEmpty);
      verify(() => repo.getClosingRate(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate"))).called(1);
    } );

    test( 'should return the failure of the available pairs', () async {
      // Arrange
      when(repo.getAvailablePairs).thenAnswer((_) async => left(ServerFailure(unavailable)));

      // Act
      final result = await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2026-02");

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
      verifyNever(() => repo.getClosingRate(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate")));
    } );

    test( 'should return the repo failure when any pair fails', () async {
      // Arrange
      stubClosing(left(UnauthorizedFailure(unavailable)));

      // Act
      final result = await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2026-02");

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );
}
