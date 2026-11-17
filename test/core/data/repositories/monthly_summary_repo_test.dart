import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockMonthlySummaryLocalDataSource dataSource;
  late MonthlySummaryRepoImpl repo;

  const model = MonthlySummaryModel(
    monthKey: "2026-05",
    revenue: 1000000,
    essentialSpent: 450000,
    nonEssentialSpent: 250050,
    coinAcronym: "BRL",
  );

  setUpAll( () {
    registerFallbackValue(<MonthlySummaryModel>[]);
  } );

  setUp( () {
    dataSource = MockMonthlySummaryLocalDataSource();
    repo = MonthlySummaryRepoImpl(dataSource);
  } );

  group( 'MonthlySummaryRepoImpl.getSummaries', () {
    test( 'should return the cached summaries', () async {
      // Arrange
      when(() => dataSource.getSummaries()).thenAnswer((_) async => [model]);

      // Act
      final result = await repo.getSummaries();

      // Assert
      expect(result.getRight().toNullable(), [model]);
    } );

    test( 'should return UnauthorizedFailure when there is no signed in user', () async {
      // Arrange
      when(() => dataSource.getSummaries()).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      // Act
      final result = await repo.getSummaries();

      // Assert
      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );

  group( 'MonthlySummaryRepoImpl.saveSummaries', () {
    test( 'should convert the entities to models before saving', () async {
      // Arrange
      when(() => dataSource.saveSummaries(any())).thenAnswer((_) async {});
      const entity = MonthlySummaryEntity(monthKey: "2026-04", revenue: 1, essentialSpent: 2, nonEssentialSpent: 3, coinAcronym: "USD");

      // Act
      final result = await repo.saveSummaries([entity]);

      // Assert
      expect(result.isRight(), isTrue);
      final saved = verify(() => dataSource.saveSummaries(captureAny())).captured.single as List<MonthlySummaryModel>;
      expect(saved.single, isA<MonthlySummaryModel>());
      expect(saved.single.props, entity.props);
    } );

    test( 'should return GeneralFailure when the data source can not write', () async {
      // Arrange
      when(() => dataSource.saveSummaries(any())).thenThrow(GeneralException("PlatformException(write)"));

      // Act
      final result = await repo.saveSummaries([model]);

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );

  group( 'MonthlySummaryRepoImpl.deleteMonth', () {
    test( 'should delete the informed month', () async {
      // Arrange
      when(() => dataSource.deleteMonth(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.deleteMonth("2026-05");

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteMonth("2026-05")).called(1);
    } );

    test( 'should return UnauthorizedFailure when there is no signed in user', () async {
      // Arrange
      when(() => dataSource.deleteMonth(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      // Act
      final result = await repo.deleteMonth("2026-05");

      // Assert
      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );
  } );

  group( 'MonthlySummaryRepoImpl.clear', () {
    test( 'should clear the cache', () async {
      // Arrange
      when(() => dataSource.clear()).thenAnswer((_) async {});

      // Act
      final result = await repo.clear();

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => dataSource.clear()).called(1);
    } );

    test( 'should return GeneralFailure for an unexpected error', () async {
      // Arrange
      when(() => dataSource.clear()).thenThrow(StateError("boom"));

      // Act
      final result = await repo.clear();

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );
}
