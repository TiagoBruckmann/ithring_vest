import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/financial_health_path.dart';
import 'package:ithring_vest/modules/financial_health/app/financial_health_page.dart';

class FinancialHealthRoute {
  static final _paths = FinancialHealthPath();
  static FinancialHealthRoute? _instance;

  static FinancialHealthRoute getInstance() => _instance ??= FinancialHealthRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.financialHealth,
      builder: ( context, state ) => const FinancialHealthPage(),
    ),
  ];
}
