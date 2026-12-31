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

typedef _ChatSharingPrompt = Future<bool> Function(
  String provider,
  String origin,
  String? model,
);

typedef _SharingAuthorization = ({
  bool interactive,
  Object key,
  String? model,
  String origin,
  String provider,
});

class ChatSharingDialog({final _ChatSharingPrompt prompt = _prompt}) {
  final _approved = <Object>{};
  bool _showing = false;

  Future<bool> authorize(
    WorkspaceModelSelectionWithConnectionEntity config,
    String destination, {
    required bool interactive,
  }) {
    final origin = _origin(destination);
    if (origin == null) return Future.syncValue(false);

    return _authorize((
      interactive: interactive,
      key: (config: config, destination: destination, kind: 'local'),
      model: config.workspaceModelSelection.modelId,
      origin: origin,
      provider: config.modelsProvider.name,
    ));
  }

  Future<bool> authorizeCloud(
    String workspaceId,
    String destination, {
    required bool interactive,
  }) {
    final origin = _origin(destination);
    if (origin == null) return Future.syncValue(false);

    return _authorize((
      interactive: interactive,
      key: (kind: 'cloud', origin: origin, workspaceId: workspaceId),
      model: null,
      origin: origin,
      provider: Uri.parse(origin).host,
    ));
  }

  Future<bool> _authorize(_SharingAuthorization request) async {
    if (_approved.contains(request.key)) return true;
    if (!request.interactive || _showing) return false;

    _showing = true;
    try {
      final allowed = await prompt(
        request.provider,
        request.origin,
        request.model,
      );
      if (allowed) {
        final _ = _approved.add(request.key);
      }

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

Future<bool> _prompt(String provider, String origin, String? model) {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return Future.syncValue(false);

  return _showPrompt(context, provider, origin, model);
}

Future<bool> _showPrompt(
  BuildContext context,
  String provider,
  String origin,
  String? model,
) async {
  final allowed = await showDialog<bool>(
    context: context,
    builder: (_) => _ChatSharingPromptDialog(
      provider: provider,
      origin: origin,
      model: model,
    ),
  );

  return allowed ?? false;
}

class const _ChatSharingPromptDialog({
  required final String provider,
  required final String origin,
  required final String? model,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: TextLocale(LocaleKeys.chat_sharing_title, args: [provider]),
    content: _ChatSharingPromptBody(origin: origin, model: model),
    actions: const [_ChatSharingCancelButton(), _ChatSharingAllowButton()],
    scrollable: true,
  );
}

class const _ChatSharingPromptBody({
  required final String origin,
  required final String? model,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextLocale(
    LocaleKeys.chat_sharing_body,
    args: [
      origin,
      model ?? LocaleKeys.chat_sharing_cloud_model.tr(context: context),
    ],
  );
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
