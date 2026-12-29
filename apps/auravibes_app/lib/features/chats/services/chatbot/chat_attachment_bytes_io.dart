import 'dart:io';

import 'package:auravibes_app/features/chats/services/chat_attachment_modality.dart';

abstract final class ChatAttachmentBytesIo {
  static Future<List<int>?> read(String localPath, {int? maxBytes}) async {
    final file = File(localPath);
    if (!file.existsSync()) return null;
    final size = await file.length();
    if (size > ChatAttachmentModality.maxChatAttachmentBytes ||
        (maxBytes != null && size > maxBytes)) {
      return null;
    }

    return await file.readAsBytes();
  }
}

// ignore: unused-code, conditional import implementation used on IO platforms.
typedef ChatAttachmentBytes = ChatAttachmentBytesIo;
