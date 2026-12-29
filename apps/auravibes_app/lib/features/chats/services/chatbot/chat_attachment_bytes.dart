import 'package:auravibes_app/data/repositories/attachment_file_store.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chat_attachment_bytes_web.dart'
    if (dart.library.io) 'package:auravibes_app/features/chats/services/chatbot/chat_attachment_bytes_io.dart'
    as platform;
import 'package:auravibes_app/features/workspaces/models/workspace_asset_location.dart';

abstract final class ChatAttachmentBytes {
  static Future<List<int>?> read(String localPath, {int? maxBytes}) {
    final reference = WorkspaceAssetLocation.parse(localPath);
    if (reference == null) {
      return platform.ChatAttachmentBytes.read(localPath, maxBytes: maxBytes);
    }

    return AttachmentFileStore(storageNamespace: reference.namespace)
        .readAsset(reference.assetId);
  }
}
