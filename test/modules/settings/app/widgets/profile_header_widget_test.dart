import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/modules/settings/app/widgets/profile_header_widget.dart';

import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  group( 'ProfileHeaderWidget.initialsOf', () {
    final cases = {
      "Murtagh": "M",
      "murtagh morzansson": "MM",
      "  Murtagh   de   Morzansson  ": "MM",
      "Élio": "É",
      "": "",
      "   ": "",
    };

    for ( final entry in cases.entries ) {
      test( 'should return "${entry.value}" for "${entry.key}"', () {
        expect(ProfileHeaderWidget.initialsOf(entry.key), entry.value);
      } );
    }
  } );

  group( 'ProfileHeaderWidget', () {
    testWidgets( 'should show the initials, the name, the e-mail and the month of the register', ( tester ) async {
      // Act
      await pumpApp(tester, ProfileHeaderWidget(user: buildUser()));

      // Assert
      expect(find.text("M"), findsOneWidget);
      expect(find.text("Murtagh"), findsOneWidget);
      expect(find.text("murtagh@example.com"), findsOneWidget);
      expect(find.text("Membro desde"), findsOneWidget);
      expect(find.text("Maio de 2024"), findsOneWidget);
    } );
  } );
}
