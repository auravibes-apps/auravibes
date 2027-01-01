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
    if (state.key != null) return const _ReadyMessage();

    return _AuthorizationForm(
      failed: _failed,
      attempt: _attempt,
      controller: _code,
      busy: _busy,
      onStart: _start,
      onFinish: _finish,
      onCancel: _reset,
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

class const _AuthorizationForm({
  required final bool failed,
  required final OpenRouterAuthorization? attempt,
  required final TextEditingController controller,
  required final bool busy,
  required final Future<void> Function() onStart,
  required final Future<void> Function(OpenRouterAuthorization) onFinish,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final attempt = this.attempt;

    return AuraColumn(
      children: [
        if (failed) const _FailedMessage(),
        if (attempt == null)
          _ConnectButton(onPressed: onStart)
        else
          _CodeEntry(
            attempt: attempt,
            controller: controller,
            busy: busy,
            onFinish: onFinish,
            onCancel: onCancel,
          ),
      ],
      spacing: .sm,
      crossAxisAlignment: .stretch,
    );
  }
}

class const _ReadyMessage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const TextLocale(LocaleKeys.models_screens_add_provider_openrouter_ready);
}

class const _FailedMessage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const TextLocale(
    LocaleKeys.models_screens_add_provider_openrouter_failed,
  );
}

class const _ConnectButton({required final Future<void> Function() onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: () => unawaited(onPressed()),
    child: const TextLocale(
      LocaleKeys.models_screens_add_provider_openrouter_connect,
    ),
  );
}

class const _CodeEntry({
  required final OpenRouterAuthorization attempt,
  required final TextEditingController controller,
  required final bool busy,
  required final Future<void> Function(OpenRouterAuthorization) onFinish,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _CodeInput(controller: controller),
      _ConfirmButton(busy: busy, onPressed: () => unawaited(onFinish(attempt))),
      _CancelButton(onPressed: onCancel),
    ],
    spacing: .sm,
    crossAxisAlignment: .stretch,
  );
}

class const _CodeInput({required final TextEditingController controller})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraInput(
    controller: controller,
    label: const TextLocale(
      LocaleKeys.models_screens_add_provider_openrouter_code,
    ),
    obscureText: true,
  );
}

class const _ConfirmButton({
  required final bool busy,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: const TextLocale(LocaleKeys.common_confirm),
    isLoading: busy,
    disabled: busy,
  );
}

class const _CancelButton({required final VoidCallback onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: const TextLocale(
      LocaleKeys.models_screens_add_provider_cancel_connection,
    ),
    variant: .outlined,
  );
}
