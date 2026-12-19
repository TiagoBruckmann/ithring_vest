import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';

void main() {
  group( 'FinancialHealthPillarEnum', () {
    test( 'should have the five pillars with their keys', () {
      // Act / Assert
      expect(FinancialHealthPillarEnum.values.map((pillar) => pillar.key), ["security", "control", "credit", "wealth", "planning"]);
    } );

    test( 'should read every pillar back from its key', () {
      for ( final pillar in FinancialHealthPillarEnum.values ) {
        // Act / Assert
        expect(FinancialHealthPillarEnum.fromKey(pillar.key), pillar);
      }
    } );

    test( 'should throw FormatException when the key is unknown', () {
      // Act / Assert
      expect(() => FinancialHealthPillarEnum.fromKey("SECURITY"), throwsFormatException);
    } );
  } );
}
