import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_route.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  test( 'DashPath should expose the dashboard path as a singleton', () {
    expect(DashPath().dashboard, "/dashboard");
    expect(identical(DashPath(), DashPath()), isTrue);
  } );

  test( 'DashRoute should be a singleton with the dashboard route', () {
    expect(identical(DashRoute.getInstance(), DashRoute.getInstance()), isTrue);
    expect(DashRoute.getInstance().routes, hasLength(1));
  } );

  testWidgets( 'DashRoute should build the DashboardPage for the dashboard path', ( tester ) async {
    // Arrange / Act
    await pumpRouterApp(tester, routes: DashRoute.getInstance().routes, initialLocation: DashPath().dashboard);

    // Assert
    expect(find.byType(DashboardPage), findsOneWidget);
  } );
}
