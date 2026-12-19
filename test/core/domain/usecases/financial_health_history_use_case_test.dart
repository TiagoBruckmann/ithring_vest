import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/repositories/financial_health_repo.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';

class _MockFinancialHealthRepo extends Mock implements FinancialHealthRepo {}

void main() {
  late _MockFinancialHealthRepo repo;

  FinancialHealthEvaluationEntity evaluation( int score ) {
    return FinancialHealthEvaluationEntity(
      score: score,
      level: FinancialHealthLevelEnum.fromScore(score),
      isComplete: true,
      dataConfidence: 100,
      pillars: const [],
      netWorth: 100000,
      coinAcronym: "BRL",
      evaluatedAt: DateTime.utc(2026, 11, 19, 12),
      matrixVersion: 1,
    );
  }

  FinancialHealthHistoryUseCase build( DateTime now ) => FinancialHealthHistoryUseCase(repo, FixedClock(now));

  setUpAll( () {
    registerFallbackValue(FinancialHealthRecordEntity(monthKey: "2000-01", evaluation: evaluation(0)));
  } );

  setUp( () {
    repo = _MockFinancialHealthRepo();
  } );

  group( 'FinancialHealthHistoryUseCase.currentMonthKey', () {
    test( 'should be the local budget month of the clock', () {
      // Act / Assert
      expect(build(DateTime(2026, 11, 19, 10)).currentMonthKey, "2026-11");
      expect(build(DateTime(2027)).currentMonthKey, "2027-01");
    } );

    test( 'should expose the clock time', () {
      // Arrange
      final now = DateTime(2026, 11, 19, 10, 30);

      // Act / Assert
      expect(build(now).now(), now);
    } );
  } );

  group( 'FinancialHealthHistoryUseCase.getHistory', () {
    test( 'should read the records from 6 months before the current month', () async {
      // Arrange
      final records = [FinancialHealthRecordEntity(monthKey: "2026-05", evaluation: evaluation(40))];
      when(() => repo.getRecords(fromMonthKey: any(named: "fromMonthKey"))).thenAnswer((_) async => right(records));

      // Act
      final result = await build(DateTime(2026, 11, 19)).getHistory();

      // Assert
      expect(result.getRight().toNullable(), records);
      verify(() => repo.getRecords(fromMonthKey: "2026-05")).called(1);
    } );

    test( 'should cross the year boundary', () async {
      // Arrange
      when(() => repo.getRecords(fromMonthKey: any(named: "fromMonthKey"))).thenAnswer((_) async => right(const []));

      // Act
      await build(DateTime(2026, 3, 31, 23, 59)).getHistory();

      // Assert
      verify(() => repo.getRecords(fromMonthKey: "2025-09")).called(1);
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.getRecords(fromMonthKey: any(named: "fromMonthKey"))).thenAnswer((_) async => left(ServerFailure("error")));

      // Act
      final result = await build(DateTime(2026, 11, 19)).getHistory();

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'FinancialHealthHistoryUseCase.saveCurrentMonth', () {
    test( 'should save the evaluation as the record of the current month and return it', () async {
      // Arrange
      final expected = FinancialHealthRecordEntity(monthKey: "2026-11", evaluation: evaluation(75));
      when(() => repo.saveRecord(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await build(DateTime(2026, 11, 19)).saveCurrentMonth(evaluation(75));

      // Assert
      expect(result.getRight().toNullable(), expected);
      verify(() => repo.saveRecord(expected)).called(1);
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.saveRecord(any())).thenAnswer((_) async => left(UnauthorizedFailure("unauthorized")));

      // Act
      final result = await build(DateTime(2026, 11, 19)).saveCurrentMonth(evaluation(75));

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );
}
