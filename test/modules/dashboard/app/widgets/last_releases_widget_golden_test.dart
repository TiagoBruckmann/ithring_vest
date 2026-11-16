@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/last_releases_widget.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'LastReleasesWidget golden (${mode.name})', ( tester ) async {
      final useCase = MockReleaseUseCase();
      when(useCase.getLastReleases).thenAnswer((_) async => right([
        buildRelease(id: "a"),
        buildRelease(id: "b", type: ReleaseTypeEnum.revenue, description: "Salário de maio", amount: 500000),
        buildRelease(id: "c", type: ReleaseTypeEnum.transfer, description: "Reserva", amount: 10000),
        buildRelease(id: "d", type: ReleaseTypeEnum.transfer, description: "Envio para o exterior", amount: 100000, destinationAmount: 19826, destinationCoin: usd),
      ]));
      final store = ReleaseMobx(useCase);
      await store.getLastReleases();

      await pumpApp(tester, goldenBox(LastReleasesWidget(releaseMobx: store)), themeMode: mode);

      await expectGolden(tester, "last_releases_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
