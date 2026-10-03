import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_account_page.dart';
import 'package:ithring_vest/modules/wallet/app/create_upd_credit_card_page.dart';
import 'package:ithring_vest/modules/wallet/app/wallet_page.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_path.dart';

class WalletRoute {
  static final _paths = WalletPath();
  static WalletRoute? _instance;

  static WalletRoute getInstance() => _instance ??= WalletRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.wallet,
      builder: ( context, state ) => const WalletPage(),
    ),
    GoRoute(
      path: _paths.addAccount,
      builder: ( context, state ) => CreateUpdAccountPage(
        account: state.extra as AccountEntity?,
      ),
    ),
    GoRoute(
      path: _paths.addCard,
      builder: ( context, state ) => CreateUpdCreditCardPage(
        card: state.extra as CardEntity?,
      ),
    ),
  ];
}
