import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_amount_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';

/// Builds the account hierarchy (1 father -> N children, no grandchildren) and the
/// runtime aggregators. Nothing here is persisted.
///
/// Values in other currencies are converted by the [QuoteSnapshot]; without a quotation for the
/// pair they are not summed (they keep their own value and currency). Crypto accounts use their
/// market value when there is a price ([AccountEntity.valueInCents]).
@injectable
class AccountAggregator {

  const AccountAggregator();

  List<AccountEntity> buildHierarchy( List<AccountEntity> accounts, { QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    final valued = accounts.map((account) => account.withMarketAmount(quotes.marketValue(account))).toList();

    final roots = valued.where((account) => !account.isChild).toList();
    final rootIds = roots.map((account) => account.id.trim()).toSet();

    final Map<String, List<AccountEntity>> childrenByFather = {};
    for ( final account in valued.where((account) => account.isChild) ) {
      final fatherId = account.father.trim();

      // A child whose father is not visible (blocked, deleted or itself a child)
      // is shown as an independent account instead of disappearing.
      if ( !rootIds.contains(fatherId) ) {
        roots.add(account);
        continue;
      }

      childrenByFather.putIfAbsent(fatherId, () => []).add(account);
    }

    final result = roots
        .map((root) => _withAggregators(root, childrenByFather[root.id.trim()] ?? const [], quotes))
        .toList();

    return result..sort(_compareByTotal);
  }

  /// Totals of every account (fathers and children) grouped by currency, user's currency first.
  /// Accounts with a quotation to the user's currency are converted into it; the others stay in
  /// their own currency.
  List<CoinAmountEntity> totalsByCoin( List<AccountEntity> hierarchy, { required CoinEntity userCoin, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    final Map<String, CoinAmountEntity> totals = {};

    for ( final account in flatten(hierarchy) ) {
      final acronym = account.coinAcronym ?? "";
      final converted = quotes.convert(account.valueInCents, from: acronym, to: userCoin.acronym);

      if ( converted != null ) {
        final current = totals[userCoin.acronym] ?? CoinAmountEntity(
          coinAcronym: userCoin.acronym,
          coinSymbol: userCoin.symbol,
          thousandSeparator: userCoin.thousandSeparator,
          decimalSeparator: userCoin.decimalSeparator,
          decimalPlaces: userCoin.decimalPlaces,
          amount: 0,
        );

        totals[userCoin.acronym] = current.add(converted);
        continue;
      }

      final current = totals[acronym] ?? CoinAmountEntity(
        coinAcronym: acronym,
        coinSymbol: account.coinSymbol ?? "",
        thousandSeparator: account.thousandSeparator ?? "",
        decimalSeparator: account.decimalSeparator ?? "",
        decimalPlaces: account.decimalPlaces,
        amount: 0,
      );

      totals[acronym] = current.add(account.valueInCents);
    }

    final list = totals.values.toList();
    list.sort((a, b) {
      if ( a.coinAcronym == userCoin.acronym ) {
        return -1;
      }

      if ( b.coinAcronym == userCoin.acronym ) {
        return 1;
      }

      return a.coinAcronym.compareTo(b.coinAcronym);
    });

    return list;
  }

  List<AccountEntity> flatten( List<AccountEntity> hierarchy ) {
    return [
      for ( final account in hierarchy ) ...[account, ...account.allChildren],
    ];
  }

  AccountEntity? findEmergencyReserve( List<AccountEntity> hierarchy ) {
    for ( final account in flatten(hierarchy) ) {
      if ( account.isEmergencyReserve ) {
        return account;
      }
    }

    return null;
  }

  AccountEntity _withAggregators( AccountEntity father, List<AccountEntity> children, QuoteSnapshot quotes ) {
    final List<AccountEntity> accountsChildren = [];
    final List<AccountEntity> investmentChildren = [];
    int childrenAmount = 0;
    int investmentAmount = 0;

    for ( final child in children ) {
      // Children in another currency enter converted to the father's currency (or not at all).
      final value = quotes.convert(child.valueInCents, from: child.coinAcronym ?? "", to: father.coinAcronym ?? "") ?? 0;

      if ( child.isInvestmentAccount ) {
        investmentChildren.add(child);
        investmentAmount += value;
        continue;
      }

      accountsChildren.add(child);
      childrenAmount += value;
    }

    accountsChildren.sort((a, b) => b.valueInCents.compareTo(a.valueInCents));
    investmentChildren.sort((a, b) => b.valueInCents.compareTo(a.valueInCents));

    return father.copyWith(
      accountsChildren: accountsChildren,
      investmentChildren: investmentChildren,
      childrenAmount: childrenAmount,
      investmentAmount: investmentAmount,
      totalAmount: father.valueInCents + childrenAmount + investmentAmount,
    );
  }

  int _compareByTotal( AccountEntity a, AccountEntity b ) {
    if ( a.isDefault != b.isDefault ) {
      return a.isDefault ? -1 : 1;
    }

    return b.totalAmount.compareTo(a.totalAmount);
  }

}
