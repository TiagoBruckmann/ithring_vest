import 'package:go_router/go_router.dart';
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
  ];
}
