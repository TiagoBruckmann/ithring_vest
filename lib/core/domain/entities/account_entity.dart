import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/session.dart';

class AccountEntity extends Equatable {

  /// Default type account (liquibase) that identifies the emergency reserve.
  static const String emergencyReserveType = "default_type_account.emergency_reserve";

  final String id, name, typeAccount, amount, oldBalance, father;
  final bool isDefault, isBlocked, isInvestmentAccount, hasRate, hasQtdStock;
  final int investmentAmount, childrenAmount, totalAmount, decimalPlaces, rate;
  final double qtdStock;
  final IconEntity? icon;
  final String? coinAcronym, coinSymbol, thousandSeparator, decimalSeparator;
  final List<AccountEntity> investmentChildren, accountsChildren;

  /// Ticker used by the crypto quotation (e.g. "BTC"), copied from the type account.
  final String? cryptoTicker;

  /// Ticker of an asset created by the import of a brokerage note (e.g. "PETR4"); null otherwise.
  final String? ticker;

  /// Market value (quantity x current price) in minor units, calculated at runtime from the
  /// quotation and never persisted. Null when there is no quotation for this account.
  final int? marketAmountInCents;

  AccountEntity({
    required this.name, required this.typeAccount,
    required this.amount, required this.oldBalance, required this.isDefault,
    required this.isBlocked, required this.isInvestmentAccount,
    required this.qtdStock, required this.hasRate, required this.hasQtdStock, this.icon, this.id = "",
    this.father = "", this.coinAcronym, this.coinSymbol, this.thousandSeparator,
    this.decimalSeparator, this.investmentAmount = 0, this.childrenAmount = 0,
    this.totalAmount = 0, this.decimalPlaces = 2, this.rate = 0,
    this.cryptoTicker, this.marketAmountInCents, this.ticker,
    List<AccountEntity>? investmentChildren, List<AccountEntity>? accountsChildren,
  })  : investmentChildren = investmentChildren ?? [],
        accountsChildren = accountsChildren ?? [];

  const AccountEntity.empty()
      : id = "",
        name = "fields.father_account.hint",
        coinAcronym = "",
        coinSymbol = "",
        thousandSeparator = "",
        decimalSeparator = "",
        typeAccount = "",
        amount = "",
        oldBalance = "",
        father = "",
        isDefault = false,
        isBlocked = false,
        isInvestmentAccount = false,
        qtdStock = 0,
        icon = null,
        investmentChildren = const [],
        accountsChildren = const [],
        investmentAmount = 0,
        childrenAmount = 0,
        totalAmount = 0,
        decimalPlaces = 2,
        rate = 0,
        hasRate = false,
        hasQtdStock = false,
        cryptoTicker = null,
        marketAmountInCents = null,
        ticker = null;

  factory AccountEntity.createAccount( String name, String amount, CoinEntity coin, TypeAccountEntity typeAccount, { bool isDefaultAccount = false, double qtdStock = 0, double rate = 0, String father = "", String? ticker, String id = "" }) {
    return AccountEntity(
      id: id,
      name: name,
      typeAccount: typeAccount.name,
      amount: amount,
      oldBalance: Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
      isDefault: isDefaultAccount,
      isInvestmentAccount: typeAccount.isInvestmentAccount,
      isBlocked: false,
      qtdStock: qtdStock,
      icon: typeAccount.icon,
      coinAcronym: coin.acronym,
      coinSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
      hasRate: typeAccount.hasRate,
      hasQtdStock: typeAccount.hasQtdStock,
      rate: Session.coinFormatter.doubleToInt(rate),
      father: father,
      cryptoTicker: typeAccount.cryptoTicker,
      ticker: ticker,
    );
  }

  /// Own balance in minor units, parsed with the account currency separators.
  int get amountInCents => Session.coinFormatter.maskToInt(amount, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);

  int get oldBalanceInCents => Session.coinFormatter.maskToInt(oldBalance, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);

  bool get isCrypto => ( cryptoTicker ?? "" ).trim().isNotEmpty;

  /// Value used by the aggregators: the market value when there is a quotation, otherwise the
  /// balance typed by the user.
  int get valueInCents => marketAmountInCents ?? amountInCents;

  /// Own value shown on the screens: the market value when there is one, otherwise the balance.
  String get displayAmount {
    final market = marketAmountInCents;
    return ( market == null ) ? amount : formatAmount(market);
  }

  bool get isEmergencyReserve => typeAccount.trim() == emergencyReserveType;

  bool get hasChildren => accountsChildren.isNotEmpty || investmentChildren.isNotEmpty;

  bool get isChild => father.trim().isNotEmpty;

  List<AccountEntity> get allChildren => [...accountsChildren, ...investmentChildren];

  /// Formats a value in minor units with this account's currency.
  String formatAmount( int value ) {
    return Session.coinFormatter.intToCoin(value, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
  }

  AccountEntity copyWith({
    String? name,
    CoinEntity? coin,
    String? typeAccount,
    bool? isDefault,
    bool? isInvestmentAccount,
    bool? isBlocked,
    int? amount,
    int? oldBalance,
    double? qtdStock,
    IconEntity? icon,
    String? father,
    int? investmentAmount,
    int? childrenAmount,
    int? totalAmount,
    bool? hasRate,
    bool? hasQtdStock,
    int? rate,
    List<AccountEntity>? investmentChildren,
    List<AccountEntity>? accountsChildren,
    String? cryptoTicker,
  }) {

    final coinSymbol = coin?.symbol ?? this.coinSymbol;
    final thousandSeparator = coin?.thousandSeparator ?? this.thousandSeparator;
    final decimalSeparator = coin?.decimalSeparator ?? this.decimalSeparator;
    final decimalPlaces = coin?.decimalPlaces ?? this.decimalPlaces;

    String format( int value ) {
      return Session.coinFormatter.intToCoin(value, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
    }

    return AccountEntity(
      id: id,
      name: name ?? this.name,
      father: father ?? this.father,
      coinAcronym: coin?.acronym ?? coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      typeAccount: typeAccount ?? this.typeAccount,
      isDefault: isDefault ?? this.isDefault,
      isBlocked: isBlocked ?? this.isBlocked,
      isInvestmentAccount: isInvestmentAccount ?? this.isInvestmentAccount,
      amount: ( amount != null ) ? format(amount) : this.amount,
      oldBalance: ( oldBalance != null ) ? format(oldBalance) : this.oldBalance,
      qtdStock: qtdStock ?? this.qtdStock,
      icon: icon ?? this.icon,
      investmentAmount: investmentAmount ?? this.investmentAmount,
      childrenAmount: childrenAmount ?? this.childrenAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      investmentChildren: investmentChildren ?? this.investmentChildren,
      accountsChildren: accountsChildren ?? this.accountsChildren,
      rate: rate ?? this.rate,
      hasRate: hasRate ?? this.hasRate,
      hasQtdStock: hasQtdStock ?? this.hasQtdStock,
      cryptoTicker: cryptoTicker ?? this.cryptoTicker,
      marketAmountInCents: marketAmountInCents,
      ticker: ticker,
    );
  }

  /// Copy with the runtime market value replaced ([value] null removes it).
  AccountEntity withMarketAmount( int? value ) {
    return AccountEntity(
      id: id,
      name: name,
      father: father,
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      typeAccount: typeAccount,
      isDefault: isDefault,
      isBlocked: isBlocked,
      isInvestmentAccount: isInvestmentAccount,
      amount: amount,
      oldBalance: oldBalance,
      qtdStock: qtdStock,
      icon: icon,
      investmentAmount: investmentAmount,
      childrenAmount: childrenAmount,
      totalAmount: totalAmount,
      investmentChildren: investmentChildren,
      accountsChildren: accountsChildren,
      rate: rate,
      hasRate: hasRate,
      hasQtdStock: hasQtdStock,
      cryptoTicker: cryptoTicker,
      marketAmountInCents: value,
      ticker: ticker,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "user_id": Session.user.id,
      "name": name,
      "coin_acronym": coinAcronym,
      "coin_symbol": coinSymbol,
      "thousand_separator": thousandSeparator,
      "decimal_separator": decimalSeparator,
      "decimal_places": decimalPlaces,
      "type_account": typeAccount,
      "is_default": isDefault,
      "is_blocked": isBlocked,
      "is_investment_account": isInvestmentAccount,
      "icon": icon?.codePoint,
      "icon_font_family": icon?.fontFamily,
      "icon_color": icon?.color,
      "amount": amountInCents,
      "old_balance": oldBalanceInCents,
      "qtd_stock": qtdStock,
      "father": father,
      "has_rate": hasRate,
      "has_qtd_stock": hasQtdStock,
      "rate": rate,
      if ( isCrypto ) "crypto_ticker": cryptoTicker,
      if ( ( ticker ?? "" ).isNotEmpty ) "ticker": ticker,
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Fields of the edition. With the account as it was loaded ([original]), only what the user
  /// changed is written, so a balance moved meanwhile (e.g. the payment of a card invoice) is kept.
  Map<String, dynamic> updateJson({ AccountEntity? original }) {
    return {
      "id": id,
      if ( original == null || original.amountInCents != amountInCents ) "amount": amountInCents,
      if ( original == null || original.isBlocked != isBlocked ) "is_blocked": isBlocked,
      if ( original == null || original.qtdStock != qtdStock ) "qtd_stock": qtdStock,
      if ( original == null || original.rate != rate ) "rate": rate,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Deactivates the account as a consequence of deactivating its father.
  Map<String, dynamic> blockJson() {
    return {
      "id": id,
      "is_blocked": true,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  @override
  String toString() => "AccountEntity($id, qtd_investments: ${investmentChildren.length}, qtd_children: ${accountsChildren.length})";

  @override
  List<Object?> get props => [
    id, name, typeAccount, amount, oldBalance, father, isDefault, isBlocked, isInvestmentAccount, qtdStock,
    icon, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, investmentAmount, childrenAmount, totalAmount, decimalPlaces,
    investmentChildren, accountsChildren, rate, hasRate, hasQtdStock, cryptoTicker, marketAmountInCents, ticker,
  ];

}
