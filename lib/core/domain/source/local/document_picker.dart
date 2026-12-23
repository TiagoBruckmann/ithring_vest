import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';

/// Lets the user choose a PDF on the device; injected so the UI does not call the plugin directly.
@lazySingleton
class DocumentPicker {
  const DocumentPicker();

  /// Bytes of the chosen PDF, or null when the user cancels.
  Future<Uint8List?> pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ["pdf"],
      withData: true,
    );

    return result?.files.firstOrNull?.bytes;
  }
}
