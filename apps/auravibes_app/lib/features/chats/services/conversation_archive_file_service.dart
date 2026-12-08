import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/features/chats/models/conversation_archive.dart';
import 'package:file_picker/file_picker.dart';

class const ConversationArchiveFileService() {
  bool get supportsStreaming => FilePicker.supportsSaveFileFromStream;

  Future<String?> pickArchiveJson() async {
    final file = await FilePicker.pickFile(
      type: .custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return null;

    return await _readArchive(file);
  }

  Future<bool> saveArchiveJson(
    String json, {
    String fileName = 'conversation.auravibes.json',
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(json));
    if (bytes.length > ConversationArchiveCodec.maxArchiveBytes) {
      throw const MalformedConversationArchiveException();
    }

    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
      allowedExtensions: const ['json'],
    );

    return saved != null;
  }

  Future<bool> saveArchiveStream(
    Iterable<Uint8List> chunks, {
    String fileName = 'conversation.auravibes.json',
  }) async {
    final saved = await FilePicker.saveFileFromStream(
      fileName: fileName,
      data: Stream.fromIterable(chunks),
      mimeType: 'application/json',
    );

    return saved != null;
  }

  Future<String> _readArchive(PlatformFile file) async {
    final length = await file.length();
    if (length != null && length > ConversationArchiveCodec.maxArchiveBytes) {
      throw const MalformedConversationArchiveException();
    }

    return _decodeArchiveBytes(await file.readAsBytes());
  }

  String _decodeArchiveBytes(Uint8List bytes) {
    if (bytes.length > ConversationArchiveCodec.maxArchiveBytes) {
      throw const MalformedConversationArchiveException();
    }
    try {
      return utf8.decode(bytes);
    } on FormatException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        const MalformedConversationArchiveException(),
        stackTrace,
      );
    }
  }
}
