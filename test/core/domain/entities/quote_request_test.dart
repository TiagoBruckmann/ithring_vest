import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';

void main() {
  const btc = ( ticker: "BTC", coinAcronym: "BRL" );
  const eth = ( ticker: "ETH", coinAcronym: "BRL" );

  group( 'QuoteRequest.isEmpty', () {
    test( 'should be empty without pairs', () {
      // Act / Assert
      expect(const QuoteRequest().isEmpty, isTrue);
    } );

    test( 'should not be empty with only a currency pair or only a crypto pair', () {
      // Act / Assert
      expect(const QuoteRequest(currencyPairs: {"USD-BRL"}).isEmpty, isFalse);
      expect(const QuoteRequest(cryptoPairs: {btc}).isEmpty, isFalse);
    } );
  } );

  group( 'QuoteRequest.covers', () {
    test( 'should cover a request with the same or fewer pairs', () {
      // Arrange
      const request = QuoteRequest(currencyPairs: {"USD-BRL", "EUR-BRL"}, cryptoPairs: {btc, eth});

      // Act / Assert
      expect(request.covers(request), isTrue);
      expect(request.covers(const QuoteRequest(currencyPairs: {"USD-BRL"}, cryptoPairs: {eth})), isTrue);
      expect(request.covers(const QuoteRequest()), isTrue);
    } );

    test( 'should not cover a request with a new currency pair', () {
      // Act / Assert
      expect(const QuoteRequest(currencyPairs: {"USD-BRL"}).covers(const QuoteRequest(currencyPairs: {"EUR-BRL"})), isFalse);
    } );

    test( 'should not cover a request with a new crypto pair', () {
      // Act / Assert
      expect(const QuoteRequest(cryptoPairs: {btc}).covers(const QuoteRequest(cryptoPairs: {eth})), isFalse);
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(const QuoteRequest(currencyPairs: {"USD-BRL"}), const QuoteRequest(currencyPairs: {"USD-BRL"}));
      expect(const QuoteRequest(cryptoPairs: {btc}) == const QuoteRequest(cryptoPairs: {eth}), isFalse);
    } );
  } );
}
