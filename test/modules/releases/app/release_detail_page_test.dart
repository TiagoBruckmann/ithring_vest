import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/app/edit_release_page.dart';
import 'package:ithring_vest/modules/releases/app/release_detail_page.dart';
import 'package:ithring_vest/modules/releases/app/releases_page.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_type_tabs_widget.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

/// Detail, edition and deletion of a release, opened from the list of releases.
void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(env.cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[sampleCard()]));
    when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right([buildCategory(id: "house")]));
    when(() => env.releaseUseCase.updateRelease(any(), any())).thenAnswer((_) async => right(null));
    when(() => env.releaseUseCase.deleteRelease(any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () async => env.tearDown() );

  final purchase = buildRelease(accountId: "", cardId: "card", paymentMethodId: "credit", invoiceId: "card_2026-12");

  /// Opens the list and taps [release].
  Future<void> openDetail( WidgetTester tester, ReleaseEntity release ) async {
    when(() => env.releaseUseCase.getMonthReleases(any(), after: any(named: "after"))).thenAnswer((_) async => right([release]));
    await pumpRouterApp(tester, initialLocation: ReleasesPath().releases, routes: ReleasesRoute.getInstance().routes);
    await tester.tap(find.text(release.description));
    await tester.pumpAndSettle();
    expect(find.byType(ReleaseDetailPage), findsOneWidget);
  }

  Future<void> tapText( WidgetTester tester, String text ) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group( 'ReleaseDetailPage', () {
    testWidgets( 'should show the data of the release with both actions', ( tester ) async {
      await openDetail(tester, buildRelease());

      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("name_house"), findsOneWidget);
      expect(find.text("Editar lançamento"), findsOneWidget);
      expect(find.text("Excluir lançamento"), findsOneWidget);
    } );

    testWidgets( 'should delete after the confirmation and refresh the list', ( tester ) async {
      await openDetail(tester, buildRelease());

      await tapText(tester, "Excluir lançamento");
      verifyNever(() => env.releaseUseCase.deleteRelease(any()));
      await tapText(tester, "Confirmar");

      verify(() => env.releaseUseCase.deleteRelease(any())).called(1);
      expect(find.byType(ReleaseDetailPage), findsNothing);
      expect(find.byType(ReleasesPage), findsOneWidget);
      verify(() => env.releaseUseCase.getMonthReleases(any())).called(2);
      await dismissToasts(tester);
    } );

    testWidgets( 'should stay open with the message when the deletion fails', ( tester ) async {
      when(() => env.releaseUseCase.deleteRelease(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.release_changed")));
      await openDetail(tester, buildRelease());

      await tapText(tester, "Excluir lançamento");
      await tapText(tester, "Confirmar");

      expect(find.textContaining("foi alterado ou excluído"), findsOneWidget);
      expect(find.byType(ReleaseDetailPage), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should explain a closed invoice and not offer the deletion', ( tester ) async {
      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));
      await openDetail(tester, purchase);

      expect(find.textContaining("fatura fechada ou paga"), findsOneWidget);
      expect(find.text("Editar lançamento"), findsOneWidget);
      expect(find.text("Excluir lançamento"), findsNothing);
    } );

    testWidgets( 'should show an invoice payment without actions', ( tester ) async {
      await openDetail(tester, buildRelease(type: ReleaseTypeEnum.cardPayment, description: "Fatura Roxinho"));
      expect(find.text("Pagamento de fatura"), findsWidgets);
      expect(find.text("Editar lançamento"), findsNothing);
    } );

    testWidgets( 'should show an inactive account without actions', ( tester ) async {
      await openDetail(tester, buildRelease(accountId: "gone", categoryId: "gone", paymentMethodId: "gone", description: "Antigo"));
      expect(find.text("Indisponível"), findsNWidgets(3));
      expect(find.textContaining("está inativo"), findsOneWidget);
      expect(find.text("Editar lançamento"), findsNothing);
    } );

    testWidgets( 'should show the accounts of a transfer', ( tester ) async {
      await openDetail(tester, buildRelease(type: ReleaseTypeEnum.transfer, description: "Pix", destinationAccountId: "inter", destinationAmount: 3500));
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("Inter"), findsOneWidget);
    } );

    testWidgets( 'should try again after a failed load', ( tester ) async {
      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openDetail(tester, purchase);
      expect(find.text("Não foi possível carregar o lançamento."), findsOneWidget);

      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(false));
      await tapText(tester, "Tentar novamente");
      expect(find.text("Editar lançamento"), findsOneWidget);
    } );
  } );

  group( 'EditReleasePage', () {
    testWidgets( 'should edit the release and go back to the refreshed list', ( tester ) async {
      await openDetail(tester, buildRelease());
      await tapText(tester, "Editar lançamento");
      expect(find.byType(EditReleasePage), findsOneWidget);
      expect(find.text("Editar despesa"), findsOneWidget);
      expect(find.byType(ReleaseTypeTabsWidget), findsNothing);

      await tester.enterText(find.byType(TextFormField).first, "5000");
      await tapText(tester, "Salvar alterações");

      final updated = verify(() => env.releaseUseCase.updateRelease(any(), captureAny())).captured.single as ReleaseEntity;
      expect(updated.amount, 5000);
      expect(find.byType(ReleasesPage), findsOneWidget);
      expect(find.byType(ReleaseDetailPage), findsNothing);
      verify(() => env.releaseUseCase.getMonthReleases(any())).called(2);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the error and keep the form', ( tester ) async {
      when(() => env.releaseUseCase.updateRelease(any(), any())).thenAnswer((_) async => left(GeneralFailure("toast.error.release_invoice_closed")));
      await openDetail(tester, buildRelease());
      await tapText(tester, "Editar lançamento");
      await tapText(tester, "Salvar alterações");

      expect(find.textContaining("já fechou"), findsOneWidget);
      expect(find.byType(EditReleasePage), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should lock the amount and the charge of a closed invoice', ( tester ) async {
      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));
      await openDetail(tester, purchase);
      await tapText(tester, "Editar lançamento");

      expect(tester.widget<TextFormField>(find.byType(TextFormField).first).enabled, isFalse);
      expect(find.textContaining("fatura fechada ou paga"), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
    } );

    testWidgets( 'should go back to the detail when the release cannot be edited', ( tester ) async {
      await openDetail(tester, buildRelease(categoryId: "gone"));
      await tapText(tester, "Editar lançamento");

      expect(find.byType(EditReleasePage), findsNothing);
      expect(find.byType(ReleaseDetailPage), findsOneWidget);
      await dismissToasts(tester);
    } );
  } );

  for ( final mode in goldenModes ) {
    Future<void> pump( WidgetTester tester, String path, ReleaseEntity release ) {
      return pumpRouterApp(tester, initialLocation: path, initialExtra: release, routes: ReleasesRoute.getInstance().routes, themeMode: mode);
    }

    testWidgets( 'ReleaseDetailPage golden (${mode.name})', ( tester ) async {
      await pump(tester, ReleasesPath().releaseDetail, buildRelease());
      await expectGolden(tester, "release_detail_page", mode);
    }, tags: ['golden'] );

    testWidgets( 'ReleaseDetailPage golden closed invoice (${mode.name})', ( tester ) async {
      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));
      await pump(tester, ReleasesPath().releaseDetail, purchase);
      await expectGolden(tester, "release_detail_page_closed", mode);
    }, tags: ['golden'] );

    testWidgets( 'EditReleasePage golden closed invoice (${mode.name})', ( tester ) async {
      when(() => env.invoiceUseCase.isLocked(any())).thenAnswer((_) async => right(true));
      await pump(tester, ReleasesPath().editRelease, purchase);
      await expectGolden(tester, "edit_release_page_closed", mode);
    }, tags: ['golden'] );
  }
}
