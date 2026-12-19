import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';

void main() {
  group( 'FinancialHealthLevelEnum.fromScore', () {
    final cases = <int, FinancialHealthLevelEnum>{
      0: FinancialHealthLevelEnum.bad,
      49: FinancialHealthLevelEnum.bad,
      50: FinancialHealthLevelEnum.average,
      69: FinancialHealthLevelEnum.average,
      70: FinancialHealthLevelEnum.good,
      89: FinancialHealthLevelEnum.good,
      90: FinancialHealthLevelEnum.veryGood,
      100: FinancialHealthLevelEnum.veryGood,
    };

    for ( final entry in cases.entries ) {
      test( 'should classify ${entry.key} as ${entry.value.name}', () {
        // Act
        final level = FinancialHealthLevelEnum.fromScore(entry.key);

        // Assert
        expect(level, entry.value);
      } );
    }
  } );

  group( 'FinancialHealthLevelEnum.key', () {
    test( 'should expose the i18n key suffix of each level', () {
      // Act / Assert
      expect(FinancialHealthLevelEnum.values.map((level) => level.key), ["bad", "average", "good", "very_good"]);
    } );
  } );

  group( 'FinancialHealthLevelEnum.fromKey', () {
    test( 'should read each persisted key', () {
      // Act / Assert
      for ( final level in FinancialHealthLevelEnum.values ) {
        expect(FinancialHealthLevelEnum.fromKey(level.key), level);
      }
    } );

    test( 'should be null without key', () {
      // Act / Assert
      expect(FinancialHealthLevelEnum.fromKey(null), isNull);
    } );

    test( 'should throw on an unknown key', () {
      // Act / Assert
      expect(() => FinancialHealthLevelEnum.fromKey("excellent"), throwsFormatException);
    } );
  } );
}
