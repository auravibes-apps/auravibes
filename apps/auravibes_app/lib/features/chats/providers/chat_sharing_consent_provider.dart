import 'package:auravibes_app/features/chats/services/chat_sharing_consent.dart';
import 'package:auravibes_app/features/chats/widgets/chat_sharing_dialog.dart';
import 'package:riverpod/riverpod.dart';

final chatSharingConsentProvider = Provider<ChatSharingConsent>((_) {
  const dialog = ChatSharingDialog();

  return ChatSharingConsent(prompt: dialog.confirm);
});
