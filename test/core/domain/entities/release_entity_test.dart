import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  group( 'ReleaseEntity.monthKey', () {
    test( 'should be the local budget month of the date, with two digits', () {
      // Act / Assert
      expect(buildRelease(date: DateTime(2026, 3)).monthKey, "2026-03");
      expect(buildRelease(date: DateTime(2026, 11, 30, 23, 59)).monthKey, "2026-11");
    } );

    test( 'should convert a UTC date to the local month', () {
      // Arrange
      final local = DateTime(2026, 12, 1, 0, 30);

      // Act / Assert
      expect(ReleaseEntity.monthKeyOf(local.toUtc()), "2026-12");
    } );
  } );

  group( 'ReleaseEntity effects', () {
    test( 'should charge the account and the category of an expense not paid with credit', () {
      // Arrange
      final release = buildRelease();

      // Act / Assert
      expect(release.isCredit, isFalse);
      expect(release.accountDeltas, {"checking": -3500});
      expect(release.cardDelta, 0);
      expect(release.categoryDelta, 3500);
    } );

    test( 'should charge only the card and the category of an expense paid with credit', () {
      // Arrange
      final release = buildRelease(accountId: "", cardId: "card");

      // Act / Assert
      expect(release.isCredit, isTrue);
      expect(release.accountDeltas, isEmpty);
      expect(release.cardDelta, 3500);
      expect(release.categoryDelta, 3500);
    } );

    test( 'should credit the account and the category of a revenue', () {
      // Arrange
      final release = buildRelease(type: ReleaseTypeEnum.revenue, amount: 100000, cardId: "card");

      // Act / Assert
      expect(release.isCredit, isFalse);
      expect(release.accountDeltas, {"checking": 100000});
      expect(release.cardDelta, 0);
      expect(release.categoryDelta, 100000);
    } );

    test( 'should move the amounts of a transfer, with the amount received by the destination', () {
      // Arrange
      final release = buildRelease(type: ReleaseTypeEnum.transfer, amount: 100000, destinationAccountId: "avenue", destinationAmount: 19826, destinationCoin: usd);

      // Act / Assert
      expect(release.accountDeltas, {"checking": -100000, "avenue": 19826});
      expect(release.cardDelta, 0);
      expect(release.categoryDelta, 0);
    } );
  } );

  group( 'ReleaseEntity.isCrossCurrencyTransfer', () {
    test( 'should be true only for a transfer to another ISO currency', () {
      // Act / Assert
      expect(buildRelease(type: ReleaseTypeEnum.transfer, destinationCoin: usd).isCrossCurrencyTransfer, isTrue);
      expect(buildRelease(type: ReleaseTypeEnum.transfer, destinationCoin: brl).isCrossCurrencyTransfer, isFalse);
      expect(buildRelease(type: ReleaseTypeEnum.transfer).isCrossCurrencyTransfer, isFalse);
      expect(buildRelease(destinationCoin: usd).isCrossCurrencyTransfer, isFalse);
    } );

    test( 'should compare the ISO code, never the symbol', () {
      // Arrange: same "$" symbol, different currencies.
      const cad = CoinEntity(name: "coins.CAD", acronym: "CAD", symbol: "\$", thousandSeparator: ",", decimalSeparator: ".", decimalPlaces: 2);
      final release = buildRelease(type: ReleaseTypeEnum.transfer, coin: usd, destinationCoin: cad);

      // Act / Assert
      expect(release.isCrossCurrencyTransfer, isTrue);
    } );
  } );

  group( 'ReleaseEntity category in another currency', () {
    test( 'should charge the category with its own amount', () {
      // Arrange: USD 10,00 in a BRL category = R$ 52,50.
      final release = buildRelease(amount: 1000, coin: usd, accountId: "avenue", categoryAmount: 5250, categoryCoin: brl);

      // Act / Assert
      expect(release.accountDeltas, {"avenue": -1000});
      expect(release.categoryDelta, 5250);
      expect(release.isCrossCurrencyCategory, isTrue);
    } );

    test( 'should be cross-currency only for an expense or revenue in another ISO currency', () {
      // Act / Assert
      expect(buildRelease().isCrossCurrencyCategory, isFalse);
      expect(buildRelease(type: ReleaseTypeEnum.revenue, categoryCoin: usd).isCrossCurrencyCategory, isTrue);
      expect(buildRelease(type: ReleaseTypeEnum.transfer, categoryCoin: usd).isCrossCurrencyCategory, isFalse);
      expect(ReleaseEntity(type: ReleaseTypeEnum.expense, description: "x", amount: 1, date: releaseNow, coin: brl).isCrossCurrencyCategory, isFalse);
    } );
  } );

  group( 'ReleaseEntity equality', () {
    test( 'should compare by value', () {
      // Act / Assert
      expect(buildRelease(), buildRelease());
      expect(buildRelease() == buildRelease(amount: 1), isFalse);
      expect(buildRelease().toString(), "ReleaseEntity(release, expense)");
    } );
  } );
}
