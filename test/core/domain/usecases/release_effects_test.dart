import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/usecases/release_effects.dart';

import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  group( 'ReleaseEffects.replacing', () {
    test( 'should undo every effect of a deleted release', () {
      final expense = ReleaseEffects.replacing(buildRelease(), null);
      expect(expense.accounts, {"checking": 3500});
      expect(expense.cards, isEmpty);
      expect(expense.categories, {( "2026-11", "house" ): -3500});

      final credit = ReleaseEffects.replacing(buildRelease(accountId: "", cardId: "card"), null);
      expect(credit.accounts, isEmpty);
      expect(credit.cards, {"card": -3500});
    } );

    test( 'should apply only the difference of an edited amount', () {
      final effects = ReleaseEffects.replacing(buildRelease(), buildRelease(amount: 5000));

      expect(effects.accounts, {"checking": -1500});
      expect(effects.categories, {( "2026-11", "house" ): 1500});
    } );

    test( 'should list with zero the documents that do not change', () {
      final effects = ReleaseEffects.replacing(buildRelease(), buildRelease(description: "Jantar"));

      expect(effects.accounts, {"checking": 0});
      expect(effects.categories, {( "2026-11", "house" ): 0});
    } );

    test( 'should move the charge from the account to the card and to another month', () {
      final effects = ReleaseEffects.replacing(buildRelease(), buildRelease(accountId: "", cardId: "card", date: DateTime(2026, 10, 5)));

      expect(effects.accounts, {"checking": 3500});
      expect(effects.cards, {"card": 3500});
      expect(effects.categories, {( "2026-11", "house" ): -3500, ( "2026-10", "house" ): 3500});
    } );

    test( 'should add the changes of an account that is in both sides of a transfer edition', () {
      final previous = buildRelease(type: ReleaseTypeEnum.transfer, amount: 1000, destinationAccountId: "avenue", destinationAmount: 1000);
      final next = buildRelease(type: ReleaseTypeEnum.transfer, amount: 1000, accountId: "avenue", destinationAccountId: "checking", destinationAmount: 1000);

      final effects = ReleaseEffects.replacing(previous, next);

      expect(effects.accounts, {"checking": 2000, "avenue": -2000});
      expect(effects.categories, isEmpty);
    } );
  } );
}
