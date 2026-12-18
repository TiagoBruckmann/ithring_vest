import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/financial_health_record_model.dart';
import 'package:ithring_vest/core/data/repositories/financial_health_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockFinancialHealthDataSource dataSource;
  late FinancialHealthRepoImpl repo;

  setUpAll( () {
    registerFallbackValue(FinancialHealthRecordModel.fromEntity(buildHealthRecord("2026-01")));
  } );

  setUp( () {
    dataSource = MockFinancialHealthDataSource();
    repo = FinancialHealthRepoImpl(dataSource);
  } );

  group( 'FinancialHealthRepoImpl.getRecords', () {
    test( 'should return the records from the month informed', () async {
      // Arrange
      final record = FinancialHealthRecordModel.fromEntity(buildHealthRecord("2026-11"));
      when(() => dataSource.getRecords(fromMonthKey: any(named: "fromMonthKey"))).thenAnswer((_) async => [record]);

      // Act
      final result = await repo.getRecords(fromMonthKey: "2026-05");

      // Assert
      expect(result.getRight().toNullable(), [record]);
      verify(() => dataSource.getRecords(fromMonthKey: "2026-05")).called(1);
    } );

    test( 'should return UnauthorizedFailure when the data source throws UnauthorizedException', () async {
      // Arrange
      when(() => dataSource.getRecords(fromMonthKey: any(named: "fromMonthKey"))).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      // Act
      final result = await repo.getRecords(fromMonthKey: "2026-05");

      // Assert
      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );

  group( 'FinancialHealthRepoImpl.saveRecord', () {
    test( 'should save the record as a model', () async {
      // Arrange
      when(() => dataSource.saveRecord(any())).thenAnswer((_) async {});
      final record = buildHealthRecord("2026-11");

      // Act
      final result = await repo.saveRecord(record);

      // Assert
      final saved = verify(() => dataSource.saveRecord(captureAny())).captured.single as FinancialHealthRecordModel;
      expect(result.isRight(), isTrue);
      expect(saved.props, record.props);
    } );

    test( 'should return ServerFailure when the data source throws ServerExceptions', () async {
      // Arrange
      when(() => dataSource.saveRecord(any())).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await repo.saveRecord(buildHealthRecord("2026-11"));

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
