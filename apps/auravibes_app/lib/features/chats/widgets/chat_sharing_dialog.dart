import 'package:auravibes_app/features/chats/services/chat_sharing_consent.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:material_ui/material_ui.dart';

class const ChatSharingDialog() {
  Future<bool> confirm(ChatSharingDestination destination) {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return Future.syncValue(false);

    return _showDialog(context, destination);
  }
}

Future<bool> _showDialog(
  BuildContext context,
  ChatSharingDestination destination,
) async {
  final allowed = await showDialog<bool>(
    context: context,
    builder: (_) => _ChatSharingPromptDialog(destination: destination),
  );

  return allowed ?? false;
}

class const _ChatSharingPromptDialog({
  required final ChatSharingDestination destination,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: _ChatSharingPromptTitle(destination: destination),
    content: _ChatSharingPromptBody(destination: destination),
    actions: const [_ChatSharingCancelButton(), _ChatSharingAllowButton()],
    scrollable: true,
  );
}

class const _ChatSharingPromptTitle({
  required final ChatSharingDestination destination,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (destination) {
    LocalChatSharingDestination(:final providerName) => TextLocale(
      LocaleKeys.chat_sharing_title,
      args: [providerName],
    ),
    CloudChatSharingDestination(:final providerName) => TextLocale(
      LocaleKeys.chat_sharing_cloud_title,
      args: [providerName],
    ),
  };
}

class const _ChatSharingPromptBody({
  required final ChatSharingDestination destination,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (destination) {
    LocalChatSharingDestination(:final modelId) => TextLocale(
      LocaleKeys.chat_sharing_body,
      args: [destination.origin(), modelId],
    ),
    CloudChatSharingDestination() => TextLocale(
      LocaleKeys.chat_sharing_cloud_body,
      args: [destination.origin()],
    ),
  };
}

class const _ChatSharingCancelButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.pop(context, false),
    child: const TextLocale(LocaleKeys.common_cancel),
  );
}

class const _ChatSharingAllowButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: () => Navigator.pop(context, true),
    child: const TextLocale(LocaleKeys.chat_sharing_allow),
  );
}
