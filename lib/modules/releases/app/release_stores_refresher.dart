import 'dart:async';

import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';

/// Reloads what a release changes: accounts, cards, categories and the last transactions.
abstract final class ReleaseStoresRefresher {
  static void refresh() {
    unawaited(getIt<AccountMobx>().getAccounts(forceRefresh: true));
    unawaited(getIt<CardMobx>().getCards(forceRefresh: true));
    unawaited(getIt<CategoryMobx>().getCategories(forceRefresh: true));
    unawaited(getIt<ReleaseMobx>().getLastReleases(forceRefresh: true));
  }

  /// After an edition or deletion the dashboard may be open below and is not created again, so the
  /// financial health is also updated. It waits for the lists requested above.
  static void refreshAll() {
    refresh();
    unawaited(getIt<UserMobx>().loadUserData());
  }
}
