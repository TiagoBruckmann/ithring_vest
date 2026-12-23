import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/pdf_text_reader.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdfrx/pdfrx.dart';

class _MockEntryFunctions extends Mock implements PdfrxEntryFunctions {}

class _MockDocument extends Mock implements PdfDocument {}

class _MockPage extends Mock implements PdfPage {}

void main() {
  late _MockEntryFunctions entry;
  late PdfrxEntryFunctions original;
  final bytes = Uint8List.fromList([37, 80, 68, 70]);

  setUpAll( () {
    registerFallbackValue(Uint8List(0));
    // The engine is prepared by pdfrx in the app; the tests replace it.
    expect(PdfTextReader.initialize, pdfrxFlutterInitialize);
  } );

  setUp( () {
    original = PdfrxEntryFunctions.instance;
    entry = _MockEntryFunctions();
    PdfrxEntryFunctions.instance = entry;
    PdfTextReader.initialize = () async {};
  } );

  tearDown( () {
    PdfrxEntryFunctions.instance = original;
  } );

  _MockPage page( String? text ) {
    final page = _MockPage();
    when(page.loadText).thenAnswer((_) async => ( text == null ) ? null : PdfPageRawText(text, const []));
    return page;
  }

  /// Opens the document calling the password provider like the engine does: [attempts] times, or
  /// until it returns null.
  void openWith( PdfDocument document, { required int attempts, List<String?>? passwords } ) {
    when(() => entry.openData(
      any(),
      passwordProvider: any(named: "passwordProvider"),
      sourceName: any(named: "sourceName"),
    )).thenAnswer((invocation) async {
      final provider = invocation.namedArguments[#passwordProvider] as PdfPasswordProvider;
      for ( var i = 0; i < attempts; i++ ) {
        final password = await provider();
        passwords?.add(password);
        if ( password == null ) {
          throw const PdfPasswordException("No password supplied by PasswordProvider.");
        }
      }
      return document;
    });
  }

  group( 'PdfTextReader.readPages', () {
    test( 'should return the text of each page and release the document', () async {
      // Arrange
      final document = _MockDocument();
      // Built before the stub: mocktail does not allow a `when` inside another one.
      final pdfPages = [page("Página 1"), page(null)];
      when(() => document.pages).thenReturn(pdfPages);
      when(document.dispose).thenAnswer((_) async {});
      final passwords = <String?>[];
      openWith(document, attempts: 1, passwords: passwords);

      // Act: tear-off so the const constructor runs at runtime (DI builds it with a const call).
      const create = PdfTextReader.new;
      final pages = await create().readPages(bytes, password: "123");

      // Assert
      expect(pages, ["Página 1", ""]);
      expect(passwords, ["123"]);
      verify(document.dispose).called(1);
    } );

    test( 'should try the password only once and ask it again when it is wrong', () async {
      // Arrange: the engine asks again after a wrong password; the second call gets null.
      final passwords = <String?>[];
      openWith(_MockDocument(), attempts: 2, passwords: passwords);

      // Act / Assert
      await expectLater(const PdfTextReader().readPages(bytes, password: "wrong"), throwsA(isA<PdfPasswordRequired>()));
      expect(passwords, ["wrong", null]);
    } );

    test( 'should ask the password of a protected PDF opened without one', () async {
      openWith(_MockDocument(), attempts: 1);

      await expectLater(const PdfTextReader().readPages(bytes), throwsA(isA<PdfPasswordRequired>()));
    } );

    test( 'should release the document when a page cannot be read', () async {
      // Arrange
      final document = _MockDocument();
      final broken = _MockPage();
      when(broken.loadText).thenThrow(StateError("broken"));
      when(() => document.pages).thenReturn([broken]);
      when(document.dispose).thenAnswer((_) async {});
      openWith(document, attempts: 0);

      // Act / Assert
      await expectLater(const PdfTextReader().readPages(bytes), throwsA(isA<StateError>()));
      verify(document.dispose).called(1);
    } );
  } );
}
