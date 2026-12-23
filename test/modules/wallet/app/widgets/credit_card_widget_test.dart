import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUp( () => Session.user = buildUser() );
  tearDown( () => Session.user = UserEntity.empty() );

  Future<void> pumpCard( WidgetTester tester, CardEntity card ) async {
    await pumpApp(
      tester,
      Scaffold(body: CreditCardWidget(card: card)),
      routes: [WalletPath().addCard],
    );
  }

  Color? progressColor( WidgetTester tester ) {
    return tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).color;
  }

  ThemeData theme( WidgetTester tester ) => Theme.of(tester.element(find.byType(CreditCardWidget)));

  group( 'CreditCardWidget', () {
    testWidgets( 'should show spent, available and limit in the card currency (BRL)', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, sampleCard());

      // Assert
      expect(find.text("Nubank Roxinho"), findsOneWidget);
      expect(find.text("R\$ 1.250,00"), findsOneWidget);
      expect(find.text("R\$ 3.750,00"), findsOneWidget);
      expect(find.textContaining("R\$ 5.000,00"), findsOneWidget);
      expect(find.text(Session.coinFormatter.intToPercentage(2500)), findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.25);
      expect(progressColor(tester), theme(tester).primaryColor);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    } );

    testWidgets( 'should use the USD separators when the card is linked to a USD account', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, sampleCard(coin: usd, limit: 100000, spent: 60000));

      // Assert
      expect(find.text("\$ 600.00"), findsOneWidget);
      expect(find.text("\$ 400.00"), findsOneWidget);
      expect(progressColor(tester), theme(tester).colorScheme.onTertiary);
    } );

    testWidgets( 'should use the error color and the blocked icon when the limit is almost used and the card is blocked', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, sampleCard(spent: 450000, isActive: false));

      // Assert
      expect(progressColor(tester), theme(tester).colorScheme.error);
      expect(find.byIcon(Icons.lock_open_outlined), findsOneWidget);
    } );

    testWidgets( 'should clamp the progress to 1 when the spent is over the limit', ( tester ) async {
      // Arrange / Act
      await pumpCard(tester, sampleCard(spent: 600000));

      // Assert
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 1);
    } );

    testWidgets( 'should open the card form with the card when it is tapped', ( tester ) async {
      // Arrange
      await pumpCard(tester, sampleCard());

      // Act
      await tester.tap(find.byType(CreditCardWidget));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(WalletPath().addCard)), findsOneWidget);
    } );
  } );
}
