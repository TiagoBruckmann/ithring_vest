import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_amount_entity.dart';

/// Builds the account hierarchy (1 father -> N children, no grandchildren) and the
/// runtime aggregators. Nothing here is persisted.
///
/// There is no quotation yet, so aggregators only sum children in the same currency
/// (`coin_acronym`) as the father; the others keep their own value and currency.
@injectable
class AccountAggregator {

  const AccountAggregator();

  List<AccountEntity> buildHierarchy( List<AccountEntity> accounts ) {
    final roots = accounts.where((account) => !account.isChild).toList();
    final rootIds = roots.map((account) => account.id.trim()).toSet();

    final Map<String, List<AccountEntity>> childrenByFather = {};
    for ( final account in accounts.where((account) => account.isChild) ) {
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
        .map((root) => _withAggregators(root, childrenByFather[root.id.trim()] ?? const []))
        .toList();

    return result..sort(_compareByTotal);
  }

  /// Totals of every account (fathers and children) grouped by currency, user's currency first.
  List<CoinAmountEntity> totalsByCoin( List<AccountEntity> hierarchy, { required String userCoinAcronym }) {
    final Map<String, CoinAmountEntity> totals = {};

    for ( final account in flatten(hierarchy) ) {
      final acronym = account.coinAcronym ?? "";
      final current = totals[acronym] ?? CoinAmountEntity(
        coinAcronym: acronym,
        coinSymbol: account.coinSymbol ?? "",
        thousandSeparator: account.thousandSeparator ?? "",
        decimalSeparator: account.decimalSeparator ?? "",
        decimalPlaces: account.decimalPlaces,
        amount: 0,
      );

      totals[acronym] = current.add(account.amountInCents);
    }

    final list = totals.values.toList();
    list.sort((a, b) {
      if ( a.coinAcronym == userCoinAcronym ) {
        return -1;
      }

      if ( b.coinAcronym == userCoinAcronym ) {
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

  AccountEntity _withAggregators( AccountEntity father, List<AccountEntity> children ) {
    final List<AccountEntity> accountsChildren = [];
    final List<AccountEntity> investmentChildren = [];
    int childrenAmount = 0;
    int investmentAmount = 0;

    for ( final child in children ) {
      final isSameCoin = child.coinAcronym == father.coinAcronym;

      if ( child.isInvestmentAccount ) {
        investmentChildren.add(child);
        if ( isSameCoin ) {
          investmentAmount += child.amountInCents;
        }
        continue;
      }

      accountsChildren.add(child);
      if ( isSameCoin ) {
        childrenAmount += child.amountInCents;
      }
    }

    accountsChildren.sort((a, b) => b.amountInCents.compareTo(a.amountInCents));
    investmentChildren.sort((a, b) => b.amountInCents.compareTo(a.amountInCents));

    return father.copyWith(
      accountsChildren: accountsChildren,
      investmentChildren: investmentChildren,
      childrenAmount: childrenAmount,
      investmentAmount: investmentAmount,
      totalAmount: father.amountInCents + childrenAmount + investmentAmount,
    );
  }

  int _compareByTotal( AccountEntity a, AccountEntity b ) {
    if ( a.isDefault != b.isDefault ) {
      return a.isDefault ? -1 : 1;
    }

    return b.totalAmount.compareTo(a.totalAmount);
  }

}
