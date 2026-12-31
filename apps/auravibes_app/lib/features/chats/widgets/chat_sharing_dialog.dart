import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod/riverpod.dart';

final chatSharingDialogProvider = Provider<ChatSharingDialog>(
  (_) => ChatSharingDialog(),
);

class ChatSharingDialog({
  final Future<bool> Function(String provider, String origin, String? model)
      prompt =
      _prompt,
}) {
  final _approved = <Object>{};
  bool _showing = false;

  Future<bool> authorize(
    WorkspaceModelSelectionWithConnectionEntity config,
    String destination, {
    required bool interactive,
  }) {
    final origin = _origin(destination);
    if (origin == null) return Future.value(false);

    return _authorize(
      key: (config, destination),
      provider: config.modelsProvider.name,
      origin: origin,
      model: config.workspaceModelSelection.modelId,
      interactive: interactive,
    );
  }

  Future<bool> authorizeCloud(
    String workspaceId,
    String destination, {
    required bool interactive,
  }) {
    final origin = _origin(destination);
    if (origin == null) return Future.value(false);

    return _authorize(
      key: ('cloud', workspaceId, origin),
      provider: Uri.parse(origin).host,
      origin: origin,
      model: null,
      interactive: interactive,
    );
  }

  Future<bool> _authorize({
    required Object key,
    required String provider,
    required String origin,
    required String? model,
    required bool interactive,
  }) async {
    if (_approved.contains(key)) return true;
    if (!interactive || _showing) return false;

    _showing = true;
    try {
      final allowed = await prompt(provider, origin, model);
      if (allowed) _approved.add(key);

      return allowed;
    } finally {
      _showing = false;
    }
  }
}

String? _origin(String destination) {
  final uri = Uri.tryParse(destination);
  if (uri == null ||
      !uri.isScheme('https') && !uri.isScheme('http') ||
      uri.host.isEmpty) {
    return null;
  }

  return uri.origin;
}

Future<bool> _prompt(String provider, String origin, String? model) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return false;
  final modelLabel =
      model ?? LocaleKeys.chat_sharing_cloud_model.tr(context: context);

  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: TextLocale(LocaleKeys.chat_sharing_title, args: [provider]),
          content: TextLocale(
            LocaleKeys.chat_sharing_body,
            args: [origin, modelLabel],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const TextLocale(LocaleKeys.common_cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const TextLocale(LocaleKeys.chat_sharing_allow),
            ),
          ],
        ),
      ) ??
      false;
}
