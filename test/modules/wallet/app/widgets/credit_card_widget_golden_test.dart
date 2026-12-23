@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUp( () => Session.user = buildUser() );
  tearDown( () => Session.user = UserEntity.empty() );

  for ( final mode in goldenModes ) {
    testWidgets( 'CreditCardWidget golden (${mode.name})', ( tester ) async {
      await pumpApp(
        tester,
        goldenBox(
          Column(
            spacing: 10,
            mainAxisSize: MainAxisSize.min,
            children: [
              CreditCardWidget(card: sampleCard()),
              CreditCardWidget(card: sampleCard(name: "Avenue Card", coin: usd, limit: 100000, spent: 90000, isActive: false)),
            ],
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "credit_card_widget", mode, finder: find.byKey(goldenBoxKey));
    } );
  }
}
