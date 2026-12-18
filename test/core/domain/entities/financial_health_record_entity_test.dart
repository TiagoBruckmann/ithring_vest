import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';

void main() {
  FinancialHealthEvaluationEntity evaluation( int score ) {
    return FinancialHealthEvaluationEntity(
      score: score,
      level: FinancialHealthLevelEnum.fromScore(score),
      isComplete: false,
      dataConfidence: 60,
      pillars: const [],
      netWorth: 0,
      coinAcronym: "BRL",
      evaluatedAt: DateTime.utc(2026, 11, 19),
      matrixVersion: 1,
    );
  }

  FinancialHealthRecordEntity build( String monthKey, { int score = 50 }) {
    return FinancialHealthRecordEntity(monthKey: monthKey, evaluation: evaluation(score));
  }

  group( 'FinancialHealthRecordEntity', () {
    test( 'should keep the month and the evaluation', () {
      // Act
      final record = build("2026-11", score: 80);

      // Assert
      expect(record.monthKey, "2026-11");
      expect(record.evaluation.score, 80);
    } );

    test( 'should compare by month and evaluation', () {
      // Act / Assert
      expect(build("2026-11"), build("2026-11"));
      expect(build("2026-11"), isNot(build("2026-10")));
      expect(build("2026-11"), isNot(build("2026-11", score: 51)));
    } );

    test( 'should describe only the month', () {
      // Act / Assert
      expect(build("2026-11").toString(), "FinancialHealthRecordEntity(2026-11)");
    } );
  } );
}
