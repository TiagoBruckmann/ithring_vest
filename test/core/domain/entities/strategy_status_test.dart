import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';

void main() {
  // Built at runtime (not const) so the constructors are covered.
  String describe( StrategyStatus status ) {
    return switch ( status ) {
      StrategyNoRevenue() => "no_revenue",
      StrategyOverEssential(:final difference) => "over_essential $difference",
      StrategyOverNonEssential(:final difference) => "over_non_essential $difference",
      StrategyWithin(:final essentialMargin) => "within $essentialMargin",
    };
  }

  group( 'StrategyStatus', () {
    test( 'should expose the difference of each status in the x100 scale', () {
      // Arrange
      final values = [1, 250, 0];

      // Act
      final statuses = <StrategyStatus>[
        StrategyNoRevenue(),
        StrategyOverEssential(values[0]),
        StrategyOverNonEssential(values[1]),
        StrategyWithin(values[2]),
      ];

      // Assert
      expect(statuses.map(describe), ["no_revenue", "over_essential 1", "over_non_essential 250", "within 0"]);
    } );
  } );
}
