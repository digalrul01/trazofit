import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hevy_csv_importer.dart';

/// Represents a decoded `.csv` or `.json` file selected by the user.
class PickedImportFile {
  const PickedImportFile({
    required this.filename,
    required this.content,
    required this.extension,
  });

  final String filename;
  final String content;
  final String extension;
}

typedef ImportFilePickerCallback = Future<PickedImportFile?> Function({
  List<String> allowedExtensions,
});

/// Riverpod provider wrapping native `.csv` / `.json` selection so tests can
/// override file picking deterministically without platform channels.
final importFilePickerProvider = Provider<ImportFilePickerCallback>(
  (ref) => pickImportFileFromSystem,
);

/// Opens the system file picker for the given extensions and decodes its
/// contents via bytes (with a `path` fallback), returning `null` if cancelled.
Future<PickedImportFile?> pickImportFileFromSystem({
  List<String> allowedExtensions = const ['csv', 'json'],
}) async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: allowedExtensions,
    withData: true,
  );
  if (result == null || result.files.isEmpty) {
    return null;
  }
  final picked = result.files.first;
  List<int>? bytes = picked.bytes;
  if ((bytes == null || bytes.isEmpty) && picked.path != null && picked.path!.isNotEmpty) {
    final file = File(picked.path!);
    if (await file.exists()) {
      bytes = await file.readAsBytes();
    }
  }
  final rawName = picked.name.trim();
  final fallbackExt = (picked.extension ?? '').trim().toLowerCase();
  final resolvedExt = fallbackExt.isNotEmpty
      ? fallbackExt
      : (rawName.contains('.') ? rawName.split('.').last.toLowerCase() : '');
  final content = bytes == null
      ? ''
      : await decodeCsvBytesAsync(bytes, allowMalformed: resolvedExt == 'json');

  return PickedImportFile(
    filename: rawName.isNotEmpty ? rawName : 'import.$resolvedExt',
    content: content,
    extension: resolvedExt,
  );
}
