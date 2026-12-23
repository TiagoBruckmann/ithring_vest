import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/data/repositories/release_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockReleaseDataSource releaseDataSource;

  setUpAll( () {
    registerFallbackValue(ReleaseModel.fromEntity(buildRelease()));
  } );

  setUp( () {
    releaseDataSource = MockReleaseDataSource();
  } );

  group( 'ReleaseRepoImpl.createRelease', () {
    test( 'should save the model and return it with a generated id', () async {
      // Arrange
      when(() => releaseDataSource.createRelease(any())).thenAnswer((_) async {});

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).createRelease(buildRelease(id: ""));

      // Assert
      final saved = verify(() => releaseDataSource.createRelease(captureAny())).captured.single as ReleaseModel;
      expect(saved.id, hasLength(20));
      expect(result.getRight().toNullable()?.id, saved.id);
    } );

    test( 'should keep the i18n key of a business error raised by the data source', () async {
      // Arrange
      when(() => releaseDataSource.createRelease(any())).thenThrow(GeneralException("toast.error.release_category_not_found"));

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).createRelease(buildRelease());

      // Assert
      expect(result, isA<Left<Failure, dynamic>>());
      expect(result.getLeft().toNullable()?.message, "toast.error.release_category_not_found");
    } );
  } );

  group( 'ReleaseRepoImpl.updateRelease and deleteRelease', () {
    test( 'should send the models keeping the id', () async {
      // Arrange
      when(() => releaseDataSource.updateRelease(any(), any())).thenAnswer((_) async {});
      when(() => releaseDataSource.deleteRelease(any())).thenAnswer((_) async {});
      final repo = ReleaseRepoImpl(releaseDataSource);

      // Act
      final updated = await repo.updateRelease(buildRelease(), buildRelease(amount: 5000));
      final deleted = await repo.deleteRelease(buildRelease());

      // Assert
      expect(updated.isRight(), isTrue);
      expect(deleted.isRight(), isTrue);
      final sent = verify(() => releaseDataSource.updateRelease(captureAny(), captureAny())).captured.cast<ReleaseModel>();
      expect(sent.map((model) => ( model.id, model.amount )), [( "release", 3500 ), ( "release", 5000 )]);
    } );

    test( 'should keep the i18n key of the errors', () async {
      // Arrange
      when(() => releaseDataSource.updateRelease(any(), any())).thenThrow(GeneralException("toast.error.release_changed"));
      when(() => releaseDataSource.deleteRelease(any())).thenThrow(GeneralException("toast.error.release_invoice_closed"));
      final repo = ReleaseRepoImpl(releaseDataSource);

      // Act / Assert
      expect(( await repo.updateRelease(buildRelease(), buildRelease()) ).getLeft().toNullable()?.message, "toast.error.release_changed");
      expect(( await repo.deleteRelease(buildRelease()) ).getLeft().toNullable()?.message, "toast.error.release_invoice_closed");
    } );
  } );

  group( 'ReleaseRepoImpl.getLastReleases', () {
    test( 'should return the releases of the data source', () async {
      // Arrange
      final release = ReleaseModel.fromEntity(buildRelease());
      when(() => releaseDataSource.getLastReleases(5)).thenAnswer((_) async => [release]);

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getLastReleases(5);

      // Assert
      expect(result.getRight().toNullable(), [release]);
    } );

    test( 'should convert a server error into a failure', () async {
      // Arrange
      when(() => releaseDataSource.getLastReleases(5)).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getLastReleases(5);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'ReleaseRepoImpl.getMonthReleases', () {
    test( 'should return the page of the data source, with the cursor converted to a model', () async {
      // Arrange
      final release = ReleaseModel.fromEntity(buildRelease());
      final last = buildRelease(id: "last");
      when(() => releaseDataSource.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"), startAfter: any(named: "startAfter")))
        .thenAnswer((_) async => [release]);

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getMonthReleases(monthKey: "2026-11", limit: 15, startAfter: last);

      // Assert
      expect(result.getRight().toNullable(), [release]);
      final cursor = verify(() => releaseDataSource.getMonthReleases(monthKey: "2026-11", limit: 15, startAfter: captureAny(named: "startAfter")))
        .captured.single as ReleaseModel;
      expect(cursor.id, "last");
      expect(cursor.date, last.date);
    } );

    test( 'should ask the first page without a cursor', () async {
      // Arrange
      when(() => releaseDataSource.getMonthReleases(monthKey: "2026-11", limit: 15)).thenAnswer((_) async => []);

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getMonthReleases(monthKey: "2026-11", limit: 15);

      // Assert
      expect(result.getRight().toNullable(), isEmpty);
      verify(() => releaseDataSource.getMonthReleases(monthKey: "2026-11", limit: 15)).called(1);
    } );

    test( 'should convert a server error into a failure', () async {
      // Arrange
      when(() => releaseDataSource.getMonthReleases(monthKey: "2026-11", limit: 15)).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getMonthReleases(monthKey: "2026-11", limit: 15);

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'ReleaseRepoImpl.getMonthInvestments', () {
    test( 'should return the investment releases of the month', () async {
      // Arrange
      final investment = ReleaseModel.fromEntity(buildInvestment());
      when(() => releaseDataSource.getMonthInvestments("2026-11")).thenAnswer((_) async => [investment]);

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getMonthInvestments("2026-11");

      // Assert
      expect(result.getRight().toNullable(), [investment]);
    } );

    test( 'should convert a server error into a failure', () async {
      // Arrange
      when(() => releaseDataSource.getMonthInvestments(any())).thenThrow(ServerExceptions("unavailable"));

      // Act
      final result = await ReleaseRepoImpl(releaseDataSource).getMonthInvestments("2026-11");

      // Assert
      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );
}
