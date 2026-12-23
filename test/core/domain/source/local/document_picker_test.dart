import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/document_picker.dart';

/// Platform of the file picker that answers with [result] and records the requested filter.
class _FakeFilePicker extends FilePicker {
  final FilePickerResult? result;
  _FakeFilePicker( this.result );

  FileType? type;
  List<String>? extensions;
  bool? withData;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    this.type = type;
    extensions = allowedExtensions;
    this.withData = withData;
    return result;
  }
}

void main() {
  group( 'DocumentPicker.pickPdf', () {
    test( 'should return the bytes of the chosen PDF', () async {
      // Arrange: tear-off so the const constructor runs at runtime (DI builds it with a const call).
      const create = DocumentPicker.new;
      final bytes = Uint8List.fromList([37, 80, 68, 70]);
      final picker = _FakeFilePicker(FilePickerResult([PlatformFile(name: "nota.pdf", size: 4, bytes: bytes)]));
      FilePicker.platform = picker;

      // Act
      final result = await create().pickPdf();

      // Assert
      expect(result, bytes);
      expect(picker.type, FileType.custom);
      expect(picker.extensions, ["pdf"]);
      expect(picker.withData, isTrue);
    } );

    test( 'should return null when the user cancels or no file comes back', () async {
      FilePicker.platform = _FakeFilePicker(null);
      expect(await const DocumentPicker().pickPdf(), isNull);

      FilePicker.platform = _FakeFilePicker(const FilePickerResult([]));
      expect(await const DocumentPicker().pickPdf(), isNull);
    } );
  } );
}
