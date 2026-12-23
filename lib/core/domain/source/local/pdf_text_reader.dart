import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:pdfrx/pdfrx.dart';

/// The PDF is protected and the password is missing or wrong.
class PdfPasswordRequired implements Exception {
  const PdfPasswordRequired();
}

/// Extracts the text of each page of a PDF, on the device. The document only lives in memory: it
/// is never saved, logged or sent anywhere.
@lazySingleton
class PdfTextReader {
  const PdfTextReader();

  /// Prepares the PDF engine; replaced in the tests.
  @visibleForTesting
  static Future<void> Function() initialize = pdfrxFlutterInitialize;

  /// Text of each page. Throws [PdfPasswordRequired] when the PDF is protected and [password] is
  /// missing or wrong.
  Future<List<String>> readPages( Uint8List bytes, { String? password } ) async {
    await initialize();

    var isPasswordUsed = false;
    final PdfDocument document;
    try {
      document = await PdfDocument.openData(
        bytes,
        sourceName: "brokerage_note",
        // The password is tried once: returning null afterwards stops the retries.
        passwordProvider: () {
          if ( isPasswordUsed ) {
            return null;
          }

          isPasswordUsed = true;
          return password;
        },
      );
    } on PdfPasswordException {
      throw const PdfPasswordRequired();
    }

    try {
      final pages = <String>[];
      for ( final page in document.pages ) {
        final text = await page.loadText();
        pages.add(text?.fullText ?? "");
      }

      return pages;
    } finally {
      await document.dispose();
    }
  }
}
