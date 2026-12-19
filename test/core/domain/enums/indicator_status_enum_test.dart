import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

void main() {
  group( 'IndicatorStatusEnum', () {
    test( 'should persist the snake case keys', () {
      // Act / Assert
      expect(IndicatorStatusEnum.values.map((status) => status.key), ["calculated", "insufficient_data", "not_applicable", "error"]);
    } );

    test( 'should read every status back from its key', () {
      for ( final status in IndicatorStatusEnum.values ) {
        // Act / Assert
        expect(IndicatorStatusEnum.fromKey(status.key), status);
      }
    } );

    test( 'should throw FormatException when the key is unknown', () {
      // Act / Assert
      expect(() => IndicatorStatusEnum.fromKey("unknown"), throwsFormatException);
    } );
  } );
}
