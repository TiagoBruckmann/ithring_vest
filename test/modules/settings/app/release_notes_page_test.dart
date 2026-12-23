import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/modules/settings/app/release_notes_page.dart';
import 'package:ithring_vest/modules/settings/app/widgets/release_note_card_widget.dart';
import 'package:ithring_vest/modules/settings/routes/settings_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/release_note_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  Finder semanticsLabel( String label ) {
    return find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == label);
  }

  /// Opens the page over a "home" route, as the settings open it.
  Future<void> openPage( WidgetTester tester, { bool settle = true } ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...SettingsRoute.getInstance().routes,
      ],
    );
    unawaited(router.push(SettingsPath().releaseNotes));
    if ( settle ) {
      await tester.pumpAndSettle();
      return;
    }

    await tester.pump();
  }

  group( 'ReleaseNotesPage', () {
    testWidgets( 'should show one card per version, newest first, with the installed one highlighted', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.byType(ReleaseNotesPage), findsOneWidget);
      expect(find.text("Veja o que mudou em cada versão do app"), findsOneWidget);
      expect(find.byType(ReleaseNoteCardWidget), findsNWidgets(2));
      expect(tester.getTopLeft(find.text("Versão 1.1.0")).dy, lessThan(tester.getTopLeft(find.text("Versão 1.0.0")).dy));
      expect(find.text("Sua versão"), findsOneWidget);
      final current = tester.widget<ReleaseNoteCardWidget>(find.ancestor(of: find.text("Sua versão"), matching: find.byType(ReleaseNoteCardWidget)));
      expect(current.note.version, "1.0.0");
      expect(find.text("Agende lançamentos."), findsOneWidget);
      verify(() => env.releaseNoteUseCase.getReleaseNotes("pt")).called(1);
    } );

    testWidgets( 'should read each change with its type for accessibility', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(semanticsLabel("Novidade: Agende lançamentos."), findsOneWidget);
      expect(semanticsLabel("Melhoria: Carteira mais rápida."), findsOneWidget);
      expect(semanticsLabel("Correção: Corrigido o saldo da conta pai."), findsOneWidget);
    } );

    testWidgets( 'should show the loading while the notes are read', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<ReleaseNoteEntity>>>();
      when(() => env.releaseNoteUseCase.getReleaseNotes(any())).thenAnswer((_) => completer.future);

      // Act
      await openPage(tester, settle: false);
      await tester.pump();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(right(releaseNotes));
      await tester.pumpAndSettle();
      expect(find.byType(ReleaseNoteCardWidget), findsNWidgets(2));
    } );

    testWidgets( 'should show the empty message when there are no notes', ( tester ) async {
      // Arrange
      when(() => env.releaseNoteUseCase.getReleaseNotes(any())).thenAnswer((_) async => right(const []));

      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Ainda não há novidades por aqui."), findsOneWidget);
      expect(find.text("Tentar novamente"), findsNothing);
    } );

    testWidgets( 'should show the error and load the notes again on retry', ( tester ) async {
      // Arrange
      when(() => env.releaseNoteUseCase.getReleaseNotes(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      await openPage(tester);
      expect(find.text("Não foi possível carregar as novidades."), findsOneWidget);
      when(() => env.releaseNoteUseCase.getReleaseNotes(any())).thenAnswer((_) async => right(releaseNotes));

      // Act
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ReleaseNoteCardWidget), findsNWidgets(2));
    } );

    testWidgets( 'should not highlight any card when the installed version has no notes', ( tester ) async {
      // Arrange
      when(env.appInfo.version).thenAnswer((_) async => "0.9.0");

      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Sua versão"), findsNothing);
    } );
  } );
}
