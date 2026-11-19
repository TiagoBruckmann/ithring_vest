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
    const eth = ( ticker: "ETH", coinAcronym: "BRL" );

    test( 'should return an empty snapshot without calling the repo for an empty request', () async {
      // Act
      final result = await useCase.getQuotes(const QuoteRequest(), now: now);

      // Assert
      expect(result.getRight().toNullable(), const QuoteSnapshot.empty());
      verifyZeroInteractions(repo);
    } );

    test( 'should fetch the rates and the prices with the update time in UTC', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => right([buildRate("USD", "BRL", "5.25")]));
      when(() => repo.getCryptoPrice("BTC", "BRL")).thenAnswer((_) async => right(buildCryptoPrice("BTC", "BRL", "500000")));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {btc}), now: now.toLocal());

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rate("USD", "BRL"), buildRate("USD", "BRL", "5.25"));
      expect(snapshot?.cryptoPrices.single.key, "BTC-BRL");
      expect(snapshot?.updatedAt, now);
      expect(snapshot?.updatedAt?.isUtc, isTrue);
      verify(() => repo.getExchangeRates(["USD-BRL"])).called(1);
    } );

    test( 'should fetch only the rates when there is no crypto', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => right([buildRate("USD", "BRL", "5.25")]));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}), now: now);

      // Assert
      expect(result.getRight().toNullable()?.rates, hasLength(1));
      verifyNever(() => repo.getCryptoPrice(any(), any()));
    } );

    test( 'should fetch only the prices, without calling the rates, when there is no currency pair', () async {
      // Arrange
      when(() => repo.getCryptoPrice(any(), any())).thenAnswer((invocation) async {
        return right(buildCryptoPrice(invocation.positionalArguments.first as String, "BRL", "1000"));
      });

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(cryptoPairs: {btc, eth}), now: now);

      // Assert
      expect(result.getRight().toNullable()?.cryptoPrices.map((price) => price.ticker), unorderedEquals(["BTC", "ETH"]));
      verifyNever(() => repo.getExchangeRates(any()));
    } );

    test( 'should keep what was fetched when the rates fail', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => left(ServerFailure(unavailable)));
      when(() => repo.getCryptoPrice(any(), any())).thenAnswer((_) async => right(buildCryptoPrice("BTC", "BRL", "500000")));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {btc}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rates, isEmpty);
      expect(snapshot?.cryptoPrices, hasLength(1));
    } );

    test( 'should keep what was fetched when one price fails', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => right([buildRate("USD", "BRL", "5.25")]));
      when(() => repo.getCryptoPrice("BTC", "BRL")).thenAnswer((_) async => left(UnauthorizedFailure(unavailable)));
      when(() => repo.getCryptoPrice("ETH", "BRL")).thenAnswer((_) async => right(buildCryptoPrice("ETH", "BRL", "20000")));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {btc, eth}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.rates, hasLength(1));
      expect(snapshot?.cryptoPrices.map((price) => price.ticker), ["ETH"]);
    } );

    test( 'should fail with the rates failure when everything failed', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => left(ServerFailure(unavailable)));
      when(() => repo.getCryptoPrice(any(), any())).thenAnswer((_) async => left(UnauthorizedFailure(unavailable)));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {btc}), now: now);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );

    test( 'should fail with the price failure when only prices were asked and all failed', () async {
      // Arrange
      when(() => repo.getCryptoPrice(any(), any())).thenAnswer((_) async => left(UnauthorizedFailure(unavailable)));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(cryptoPairs: {btc}), now: now);

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );

    test( 'should return an empty snapshot with the update time when nothing failed but nothing came', () async {
      // Arrange
      when(() => repo.getExchangeRates(any())).thenAnswer((_) async => right(<ExchangeRateEntity>[]));

      // Act
      final result = await useCase.getQuotes(const QuoteRequest(currencyPairs: {"USD-BRL"}), now: now);

      // Assert
      final snapshot = result.getRight().toNullable();
      expect(snapshot?.isEmpty, isTrue);
      expect(snapshot?.updatedAt, now);
    } );
  } );

  group( 'QuoteUseCase.getMonthClosingRates', () {
    setUp( () {
      when(() => repo.getClosingRates(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate")))
          .thenAnswer((_) async => right([buildRate("USD", "BRL", "5.70")]));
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
      verify(() => repo.getClosingRates(["USD-BRL"], startDate: "2026-02-01", endDate: "2026-02-28")).called(1);
    } );

    test( 'should end February on the 29th in a leap year', () async {
      // Act
      await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2028-02");

      // Assert
      verify(() => repo.getClosingRates(["USD-BRL"], startDate: "2028-02-01", endDate: "2028-02-29")).called(1);
    } );

    test( 'should end December on the 31st', () async {
      // Act
      await useCase.getMonthClosingRates(["USD-BRL", "EUR-BRL"], monthKey: "2025-12");

      // Assert
      verify(() => repo.getClosingRates(["USD-BRL", "EUR-BRL"], startDate: "2025-12-01", endDate: "2025-12-31")).called(1);
    } );

    test( 'should return the repo failure', () async {
      // Arrange
      when(() => repo.getClosingRates(any(), startDate: any(named: "startDate"), endDate: any(named: "endDate")))
          .thenAnswer((_) async => left(UnauthorizedFailure(unavailable)));

      // Act
      final result = await useCase.getMonthClosingRates(["USD-BRL"], monthKey: "2026-02");

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );
}
