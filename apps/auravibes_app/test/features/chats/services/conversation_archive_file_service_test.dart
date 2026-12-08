import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/features/chats/services/conversation_archive_file_service.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final original = fp.FilePickerPlatform.instance;
  tearDown(() => fp.FilePickerPlatform.instance = original);

  test('streams archive chunks to the picker', () async {
    final title = 'caf${String.fromCharCode(0xe9)}';
    final picker = _ArchivePicker(result: .parse('content://archive'));
    fp.FilePickerPlatform.instance = picker;
    final saved = await const ConversationArchiveFileService()
        .saveArchiveStream([
          Uint8List.fromList(utf8.encode('{"title":')),
          Uint8List.fromList(utf8.encode('"$title"}')),
        ]);
    expect(saved, isTrue);
    expect(picker.fileName, 'conversation.auravibes.json');
    expect(picker.mimeType, 'application/json');
    expect(utf8.decode(picker.bytes), '{"title":"$title"}');
  });

  test('returns false when save is canceled', () async {
    fp.FilePickerPlatform.instance = _ArchivePicker();
    expect(
      await const ConversationArchiveFileService().saveArchiveStream([]),
      isFalse,
    );
  });
}

class _ArchivePicker({final Uri? result}) extends fp.FilePickerPlatform {
  final bytes = <int>[];
  String? fileName;
  String? mimeType;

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
    await data.forEach(bytes.addAll);

    return result;
  }
}
