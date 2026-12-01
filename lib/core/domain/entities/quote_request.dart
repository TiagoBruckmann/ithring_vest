import 'package:equatable/equatable.dart';

/// Quotations needed by the user's data: currency pairs ("USD-BRL") and crypto prices
/// ("BTC-BRL", ticker and currency). Always ISO codes.
class QuoteRequest extends Equatable {
  final Set<String> currencyPairs;
  final Set<({String ticker, String coinAcronym})> cryptoPairs;

  const QuoteRequest({ this.currencyPairs = const {}, this.cryptoPairs = const {} });

  bool get isEmpty => currencyPairs.isEmpty && cryptoPairs.isEmpty;

  /// Whether everything in [other] is already in this request.
  bool covers( QuoteRequest other ) {
    return currencyPairs.containsAll(other.currencyPairs) && cryptoPairs.containsAll(other.cryptoPairs);
  }

  @override
  List<Object?> get props => [currencyPairs, cryptoPairs];
}
