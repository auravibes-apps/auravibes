import 'dart:async';

import 'package:auravibes_app/features/models/providers/add_model_provider_state.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/services/openrouter_authorization.dart';
import 'package:auravibes_app/utils/open_system_browser.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class const OpenRouterAuthorizationField({
  required final String workspaceId,
  super.key,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<OpenRouterAuthorizationField> createState() =>
      _AuthorizationState();
}

class _AuthorizationState extends ConsumerState<OpenRouterAuthorizationField> {
  final _code = TextEditingController();
  OpenRouterAuthorization? _attempt;
  bool _failed = false;
  bool _busy = false;

  @override
  void dispose() {
    _attempt?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addModelProviderStateProvider(widget.workspaceId));
    if (state.key != null) {
      return const TextLocale(
        LocaleKeys.models_screens_add_provider_openrouter_ready,
      );
    }
    final attempt = _attempt;

    return AuraColumn(
      children: [
        if (_failed)
          const TextLocale(
            LocaleKeys.models_screens_add_provider_openrouter_failed,
          ),
        if (attempt == null)
          AuraButton(
            onPressed: () => unawaited(_start()),
            child: const TextLocale(
              LocaleKeys.models_screens_add_provider_openrouter_connect,
            ),
          )
        else ...[
          AuraInput(
            controller: _code,
            label: const TextLocale(
              LocaleKeys.models_screens_add_provider_openrouter_code,
            ),
            obscureText: true,
          ),
          AuraButton(
            onPressed: () => unawaited(_finish(attempt)),
            child: const TextLocale(LocaleKeys.common_confirm),
            isLoading: _busy,
            disabled: _busy,
          ),
          AuraButton(
            onPressed: _reset,
            child: const TextLocale(
              LocaleKeys.models_screens_add_provider_cancel_connection,
            ),
            variant: .outlined,
          ),
        ],
      ],
      spacing: .sm,
      crossAxisAlignment: .stretch,
    );
  }

  void _reset({bool failed = false}) {
    _attempt?.cancel();
    _code.clear();
    setState(() {
      _attempt = null;
      _failed = failed;
      _busy = false;
    });
  }

  Future<void> _start() async {
    final attempt = OpenRouterAuthorization();
    setState(() {
      _attempt = attempt;
      _failed = false;
    });
    try {
      await OpenSystemBrowser.call(attempt.uri);
    } on Exception {
      if (mounted && _attempt == attempt) _reset(failed: true);
    }
  }

  Future<void> _finish(OpenRouterAuthorization attempt) async {
    setState(() => _busy = true);
    final notifier = ref.read(
      addModelProviderStateProvider(widget.workspaceId).notifier,
    );
    final accepted = await notifier.authorizeOpenRouter(
      attempt,
      _code.text.trim(),
    );
    if (!mounted || _attempt != attempt) return;
    _reset(failed: !accepted);
  }
}
