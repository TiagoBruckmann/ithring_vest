import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixed_clock.dart';
import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';

/// Edition of a registered release in the form.
void main() {
  late MockReleaseUseCase releaseUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockInvoiceUseCase invoiceUseCase;
  late MockQuoteUseCase quoteUseCase;
  late MockReleaseFormDataLoader dataLoader;

  ReleaseFormData lists({ String? failureMessage }) => (
    accounts: [sampleAccount(isDefault: true), sampleAccount(id: "inter", name: "Inter", amount: 30000), sampleAccount(id: "avenue", name: "Avenue", coin: usd)],
    cards: [sampleCard(), sampleCard(id: "other", name: "Outro"), sampleCard(id: "blocked", isActive: false)],
    categories: [buildCategory(id: "house"), buildCategory(id: "leisure", isEssentialExpense: false), buildCategory(id: "travel", coin: usd)],
    paymentMethods: [...samplePaymentMethods],
    failureMessage: failureMessage,
  );

  setUpAll( () {
    registerFallbackValue(buildRelease());
    registerFallbackValue(const QuoteRequest());
  } );

  setUp( () {
    Session.user = buildUser();
    releaseUseCase = MockReleaseUseCase();
    categoryUseCase = MockCategoryUseCase();
    invoiceUseCase = MockInvoiceUseCase();
    quoteUseCase = MockQuoteUseCase();
    dataLoader = MockReleaseFormDataLoader();
    when(() => quoteUseCase.getQuotes(any(), now: any(named: "now"))).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.quote_unavailable")));
    when(dataLoader.load).thenAnswer((_) async => lists());
    when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
    when(() => releaseUseCase.updateRelease(any(), any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () => Session.user = UserEntity.empty() );

  ReleaseFormCubit build() => ReleaseFormCubit(releaseUseCase, dataLoader, categoryUseCase, quoteUseCase, invoiceUseCase, FixedClock(releaseNow));

  Future<ReleaseFormCubit> loaded( ReleaseEntity release ) async {
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.loadEdition(release);
    // The quotation of another currency is fetched after the form opens and blocks the save.
    await Future<void>.delayed(Duration.zero);
    return cubit;
  }

  ReleaseFormReadyState ready( ReleaseFormCubit cubit ) => cubit.state as ReleaseFormReadyState;

  Future<ReleaseEntity> saved( ReleaseFormCubit cubit ) async {
    await cubit.save();
    return verify(() => releaseUseCase.updateRelease(any(), captureAny())).captured.single as ReleaseEntity;
  }

  group( 'ReleaseFormCubit.loadEdition', () {
    test( 'should fill the form and save it back unchanged', () async {
      final release = buildRelease(date: DateTime(2026, 11, 14, 8, 15));
      final cubit = await loaded(release);

      expect(cubit.descriptionController.text, "Almoço");
      expect(ready(cubit).account?.id, "checking");
      expect(ready(cubit).category?.id, "house");
      expect(ready(cubit).paymentMethod, pixMethod);
      expect(ready(cubit).date, DateTime(2026, 11, 14));
      expect(ready(cubit).editing, release);
      expect(ready(cubit).restoredAmount, 3500);

      final result = await saved(cubit);
      expect(result.id, release.id);
      expect(result.hasSameCharge(release), isTrue);
      expect(result.categoryAmount, 3500);
      expect(cubit.state, const ReleaseFormSuccessState("toast.success.release_updated"));
      verifyNever(() => releaseUseCase.createRelease(any(), asset: any(named: "asset")));
    } );

    test( 'should fill a transfer between currencies and a category of another currency', () async {
      final transfer = buildRelease(type: ReleaseTypeEnum.transfer, categoryId: "", paymentMethodId: "", amount: 100000, destinationAccountId: "avenue", destinationAmount: 19826, destinationCoin: usd);
      final result = await saved(await loaded(transfer));
      expect(result.destinationAmount, 19826);
      expect(result.destinationCoin?.acronym, "USD");

      final trip = await saved(await loaded(buildRelease(categoryId: "travel", categoryAmount: 700, categoryCoin: usd)));
      expect(trip.categoryAmount, 700);
    } );

    test( 'should keep the kind fixed and use a new day with the current time', () async {
      final cubit = await loaded(buildRelease());

      cubit.selectType(ReleaseTypeEnum.revenue);
      expect(ready(cubit).type, ReleaseTypeEnum.expense);

      await cubit.selectDate(DateTime(2026, 11, 10));
      expect(( await saved(cubit) ).date.toLocal(), DateTime(2026, 11, 10, 10, 30));
    } );

    test( 'should give back only what belongs to the selected account or card', () async {
      final cubit = await loaded(buildRelease(accountId: "", cardId: "card", paymentMethodId: "credit"));
      expect(ready(cubit).account?.id, "checking");
      expect(ready(cubit).restoredAmount, 3500);

      cubit.selectCard(ready(cubit).cards.last);
      expect(ready(cubit).restoredAmount, 0);

      cubit.selectPaymentMethod(pixMethod);
      expect(ready(cubit).restoredAmount, 0);
    } );

    test( 'should fix the charge of a purchase of a closed invoice', () async {
      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));
      final release = buildRelease(accountId: "", cardId: "card", paymentMethodId: "credit");
      final cubit = await loaded(release);

      cubit
        ..selectCard(ready(cubit).cards.last)
        ..selectPaymentMethod(pixMethod)
        ..selectAccount(ready(cubit).accounts.last)
        ..selectCategory(ready(cubit).categories[1]);
      await cubit.selectDate(DateTime(2026, 11, 2));

      expect(ready(cubit).isInvoiceClosed, isTrue);
      final result = await saved(cubit);
      expect(result.hasSameCharge(release), isTrue);
      expect(result.categoryId, "leisure");
    } );

    test( 'should read the categories of the month of an old release', () async {
      when(() => categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) async => right([buildCategory(id: "old")]));
      final cubit = await loaded(buildRelease(categoryId: "old", date: DateTime(2026, 10, 5)));
      expect(ready(cubit).category?.id, "old");
    } );

    test( 'should not open when something of the release is not available', () async {
      const unavailable = ReleaseFormUnavailableState("toast.error.release_edit_unavailable");

      expect(( await loaded(buildRelease(accountId: "gone")) ).state, unavailable);
      expect(( await loaded(buildRelease(categoryId: "gone")) ).state, unavailable);
      expect(( await loaded(buildRelease(paymentMethodId: "gone")) ).state, unavailable);
      expect(( await loaded(buildRelease(accountId: "", cardId: "blocked", paymentMethodId: "credit")) ).state, unavailable);
      expect(( await loaded(buildRelease(type: ReleaseTypeEnum.transfer, destinationAccountId: "gone")) ).state, unavailable);
      expect(( await loaded(buildInvestment()) ).state, unavailable);
    } );

    test( 'should close with the message of a failed load', () async {
      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      expect(( await loaded(buildRelease()) ).state, const ReleaseFormUnavailableState("toast.error.server"));

      when(() => invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
      when(() => categoryUseCase.getUserCategories(monthKey: any(named: "monthKey"))).thenAnswer((_) async => left(ServerFailure("toast.error.month")));
      expect(( await loaded(buildRelease(date: DateTime(2026, 10, 5))) ).state, const ReleaseFormUnavailableState("toast.error.month"));

      when(dataLoader.load).thenAnswer((_) async => lists(failureMessage: "toast.error.general"));
      expect(( await loaded(buildRelease()) ).state, const ReleaseFormUnavailableState("toast.error.general"));
    } );

    test( 'should emit nothing after closed', () async {
      final cubit = build();
      await cubit.loadEdition(buildRelease());
      final save = cubit.save();
      final saving = cubit.state;
      await cubit.close();
      await save;
      expect(cubit.state, saving);

      final closed = build();
      final load = closed.loadEdition(buildRelease());
      await closed.close();
      await load;
      expect(closed.state, const ReleaseFormLoadingState());
    } );

    test( 'should keep the form open when the update fails', () async {
      when(() => releaseUseCase.updateRelease(any(), any())).thenAnswer((_) async => left(GeneralFailure("toast.error.release_changed")));
      final cubit = await loaded(buildRelease());
      final states = <ReleaseFormState>[];
      final subscription = cubit.stream.listen(states.add);

      await cubit.save();
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(states.whereType<ReleaseFormErrorState>().single.message, "toast.error.release_changed");
      expect(ready(cubit).isSaving, isFalse);
    } );
  } );
}
