import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

enum _Turn { draft, approval, allowed, declined }

class const DemoWorkspaceDialog({super.key}) extends StatefulWidget {
  @override
  State<DemoWorkspaceDialog> createState() => _DemoWorkspaceDialogState();
}

class _DemoWorkspaceDialogState extends State<DemoWorkspaceDialog> {
  _Turn _turn = .draft;

  String get _reply => switch (_turn) {
    .draft => LocaleKeys.intro_flow_demo_hello,
    .approval => LocaleKeys.intro_flow_demo_request,
    .allowed => LocaleKeys.intro_flow_demo_answer,
    .declined => LocaleKeys.intro_flow_demo_denied,
  };

  @override
  Widget build(BuildContext context) => AuraAlertDialog(
    title: const TextLocale(LocaleKeys.intro_flow_demo_title),
    message: AuraColumn(
      children: [
        const TextLocale(LocaleKeys.intro_flow_demo_notice),
        const AuraText(
          child: TextLocale(LocaleKeys.intro_flow_demo_agent),
          style: .bodyLarge,
        ),
        if (_turn == .draft) TextLocale(_reply),
        const AuraCard(
          child: TextLocale(LocaleKeys.intro_flow_demo_question),
          style: .border,
        ),
        if (_turn != .draft)
          Semantics(child: TextLocale(_reply), liveRegion: true),
        _DemoActions(turn: _turn, onChange: _changeTurn),
      ],
      spacing: .md,
      crossAxisAlignment: .stretch,
    ),
    dismissLabel: const TextLocale(LocaleKeys.intro_flow_demo_exit),
  );

  void _changeTurn(_Turn turn) => setState(() => _turn = turn);
}

class const _DemoActions({
  required final _Turn turn,
  required final ValueChanged<_Turn> onChange,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (turn) {
    .draft => AuraButton(
      onPressed: () => onChange(.approval),
      child: const TextLocale(LocaleKeys.intro_flow_demo_send),
    ),
    .approval => AuraColumn(
      children: [
        AuraButton(
          onPressed: () => onChange(.allowed),
          child: const TextLocale(LocaleKeys.intro_flow_demo_allow),
        ),
        AuraButton(
          onPressed: () => onChange(.declined),
          child: const TextLocale(LocaleKeys.intro_flow_demo_deny),
          variant: .outlined,
        ),
      ],
      spacing: .sm,
      crossAxisAlignment: .stretch,
    ),
    .allowed || .declined => AuraButton(
      onPressed: () => onChange(.draft),
      child: const TextLocale(LocaleKeys.intro_flow_demo_retry),
      variant: .outlined,
    ),
  };
}
