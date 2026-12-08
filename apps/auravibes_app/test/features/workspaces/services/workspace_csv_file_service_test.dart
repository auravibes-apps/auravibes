import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/features/workspaces/services/workspace_csv_file_service.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final original = fp.FilePickerPlatform.instance;
  tearDown(() => fp.FilePickerPlatform.instance = original);

  test('streams CSV chunks and preserves Unicode', () async {
    final picker = _StreamingPicker(result: Uri.parse('content://csv'));
    fp.FilePickerPlatform.instance = picker;

    final saved = await const WorkspaceCsvFileService().saveStream(
      Stream.fromIterable(['name\r\n', 'café']),
    );

    expect(saved, isTrue);
    expect(picker.fileName, 'table.csv');
    expect(picker.mimeType, 'text/csv');
    expect(utf8.decode(picker.bytes), 'name\r\ncafé');
    expect(picker.chunks, 2);
  });

  test('reports canceled stream save', () async {
    fp.FilePickerPlatform.instance = _StreamingPicker();
    expect(
      await const WorkspaceCsvFileService().saveStream(Stream.value('csv')),
      isFalse,
    );
  });

  test('propagates failures while generating a stream', () async {
    fp.FilePickerPlatform.instance = _StreamingPicker();
    await expectLater(
      const WorkspaceCsvFileService().saveStream(
        Stream.error(StateError('export failed')),
      ),
      throwsStateError,
    );
  });
}

class _StreamingPicker({this.result}) extends fp.FilePickerPlatform {
  final Uri? result;
  String? fileName;
  String? mimeType;
  final bytes = <int>[];
  var chunks = 0;

  @override
  bool get supportsSaveFileFromStream => true;

  @override
  Future<Uri?> saveFileFromStream({
    required String fileName,
    required Stream<Uint8List> data,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    void Function(fp.FilePickerStatus)? onFileSaving,
    fp.WindowsOptions windowsOptions = const fp.WindowsOptions(),
    fp.LinuxOptions linuxOptions = const fp.LinuxOptions(),
    fp.WebOptions webOptions = const fp.WebOptions(),
  }) async {
    this.fileName = fileName;
    this.mimeType = mimeType;
    await for (final chunk in data) {
      bytes.addAll(chunk);
      chunks++;
    }
    return result;
  }
}
