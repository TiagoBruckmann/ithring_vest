import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_detail_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockReleaseUseCase releaseUseCase;
  late MockInvoiceUseCase invoiceUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockReleaseFormDataLoader dataLoader;

  ReleaseFormData lists({ String? failureMessage }) => (
    accounts: [sampleAccount(), sampleAccount(id: "avenue", name: "Avenue"), sampleAccount(id: "stock", name: "PETR4")],
    cards: [sampleCard(), sampleCard(id: "blocked", name: "Antigo", isActive: false)],
    categories: [buildCategory(id: "house")],
    paymentMethods: [...samplePaymentMethods],
    failureMessage: failureMessage,
  );

  setUpAll( () => registerFallbackValue(buildRelease()) );

  setUp( () {
    releaseUseCase = MockReleaseUseCase();
    invoiceUseCase = MockInvoiceUseCase();
    categoryUseCase = MockCategoryUseCase();
    dataLoader = MockReleaseFormDataLoader();
    when(dataLoader.load).thenAnswer((_) async => lists());
    when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
    when(() => categoryUseCase.currentMonthKey).thenReturn("2026-11");
  } );

  ReleaseDetailCubit build() => ReleaseDetailCubit(releaseUseCase, invoiceUseCase, categoryUseCase, dataLoader);

  Future<ReleaseDetailState> loaded( ReleaseEntity release ) async {
    final cubit = build();
    await cubit.load(release);
    await cubit.close();
    return cubit.state;
  }

  Future<ReleaseDetailAccess> accessOf( ReleaseEntity release ) async => ( await loaded(release) as ReleaseDetailReadyState ).access;

  group( 'ReleaseDetailCubit.load', () {
    test( 'should show the names and allow everything for an expense of an active account', () async {
      final state = await loaded(buildRelease()) as ReleaseDetailReadyState;

      expect(state.access, ReleaseDetailAccess.full);
      expect(state.access.canEdit, isTrue);
      expect(state.access.canDelete, isTrue);
      expect(state.access.messageKey, isNull);
      expect(state.accountName, "Nubank");
      expect(state.categoryName, "name_house");
      expect(state.paymentMethodName, "payment_method.pix");
      verifyNever(() => categoryUseCase.getUserCategories(monthKey: any(named: "monthKey")));
    } );

    test( 'should read the categories of the month of an old release', () async {
      when(() => categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) async => right([buildCategory(id: "old")]));

      final state = await loaded(buildRelease(categoryId: "old", date: DateTime(2026, 10, 5))) as ReleaseDetailReadyState;

      expect(state.categoryName, "name_old");
    } );

    test( 'should block the deletion of a purchase of a closed invoice', () async {
      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));

      final access = await accessOf(buildRelease(accountId: "", cardId: "card"));

      expect(access, ReleaseDetailAccess.invoiceClosed);
      expect(access.canEdit, isTrue);
      expect(access.canDelete, isFalse);
      expect(access.messageKey, isNotNull);
    } );

    test( 'should block everything when the account, the card or the destination is inactive', () async {
      expect(await accessOf(buildRelease(accountId: "gone")), ReleaseDetailAccess.inactive);
      expect(await accessOf(buildRelease(accountId: "", cardId: "blocked")), ReleaseDetailAccess.inactive);
      expect(await accessOf(buildRelease(type: ReleaseTypeEnum.transfer, destinationAccountId: "gone")), ReleaseDetailAccess.inactive);
      expect(ReleaseDetailAccess.inactive.canEdit, isFalse);
      expect(ReleaseDetailAccess.inactive.messageKey, isNotNull);
    } );

    test( 'should only show investments and invoice payments', () async {
      final investment = await loaded(buildInvestment()) as ReleaseDetailReadyState;
      expect(investment.access, ReleaseDetailAccess.investment);
      expect(investment.destinationName, "PETR4");
      expect(investment.access.messageKey, isNotNull);

      final payment = await accessOf(buildRelease(type: ReleaseTypeEnum.cardPayment));
      expect(payment, ReleaseDetailAccess.cardPayment);
      expect(payment.messageKey, isNotNull);
    } );

    test( 'should show the error of any of the loads', () async {
      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      expect(await loaded(buildRelease()), const ReleaseDetailErrorState("toast.error.server"));

      when(() => categoryUseCase.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => left(ServerFailure("toast.error.month")));
      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
      expect(await loaded(buildRelease(date: DateTime(2026, 10, 5))), const ReleaseDetailErrorState("toast.error.month"));

      when(dataLoader.load).thenAnswer((_) async => lists(failureMessage: "toast.error.general"));
      expect(await loaded(buildRelease()), const ReleaseDetailErrorState("toast.error.general"));
    } );

    test( 'should emit nothing after closed', () async {
      final pending = Completer<ReleaseFormData>();
      when(dataLoader.load).thenAnswer((_) => pending.future);
      final cubit = build();
      final load = cubit.load(buildRelease());
      await cubit.close();

      pending.complete(lists());
      await load;

      expect(cubit.state, const ReleaseDetailLoadingState());
    } );
  } );

  group( 'ReleaseDetailCubit.delete', () {
    const ready = ReleaseDetailAccess.full;

    blocTest<ReleaseDetailCubit, ReleaseDetailState>(
      'should delete the release',
      setUp: () => when(() => releaseUseCase.deleteRelease(any())).thenAnswer((_) async => right(null)),
      build: build,
      seed: () => ReleaseDetailReadyState(release: buildRelease(), access: ready),
      act: ( cubit ) => cubit.delete(),
      expect: () => [
        ReleaseDetailReadyState(release: buildRelease(), access: ready, isDeleting: true),
        const ReleaseDetailDeletedState(),
      ],
    );

    blocTest<ReleaseDetailCubit, ReleaseDetailState>(
      'should show the error and keep the detail',
      setUp: () => when(() => releaseUseCase.deleteRelease(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.release_changed"))),
      build: build,
      seed: () => ReleaseDetailReadyState(release: buildRelease(), access: ready),
      act: ( cubit ) => cubit.delete(),
      expect: () => [
        ReleaseDetailReadyState(release: buildRelease(), access: ready, isDeleting: true),
        const ReleaseDetailMessageState("toast.error.release_changed"),
        ReleaseDetailReadyState(release: buildRelease(), access: ready),
      ],
    );

    blocTest<ReleaseDetailCubit, ReleaseDetailState>(
      'should ignore the deletion when it is not allowed',
      build: build,
      seed: () => ReleaseDetailReadyState(release: buildRelease(), access: ReleaseDetailAccess.invoiceClosed),
      act: ( cubit ) => cubit.delete(),
      expect: () => <ReleaseDetailState>[],
      verify: ( _ ) => verifyNever(() => releaseUseCase.deleteRelease(any())),
    );

    test( 'should emit nothing after closed', () async {
      final pending = Completer<Either<Failure, void>>();
      when(() => releaseUseCase.deleteRelease(any())).thenAnswer((_) => pending.future);
      final cubit = build();
      await cubit.load(buildRelease());
      final delete = cubit.delete();
      await cubit.close();

      pending.complete(right(null));
      await delete;

      expect(cubit.state, isA<ReleaseDetailReadyState>());
    } );
  } );
}
