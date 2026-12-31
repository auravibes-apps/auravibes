import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

enum _Turn { draft, approval, allowed, declined }

String _replyFor(_Turn turn) => switch (turn) {
  .draft => LocaleKeys.intro_flow_demo_hello,
  .approval => LocaleKeys.intro_flow_demo_request,
  .allowed => LocaleKeys.intro_flow_demo_answer,
  .declined => LocaleKeys.intro_flow_demo_denied,
};

class const DemoWorkspaceDialog({super.key}) extends StatefulWidget {
  @override
  State<DemoWorkspaceDialog> createState() => _DemoWorkspaceDialogState();
}

class _DemoWorkspaceDialogState extends State<DemoWorkspaceDialog> {
  _Turn _turn = .draft;

  @override
  Widget build(BuildContext context) => AuraAlertDialog(
    title: const TextLocale(LocaleKeys.intro_flow_demo_title),
    message: _DemoBody(turn: _turn, onChange: _changeTurn),
    dismissLabel: const TextLocale(LocaleKeys.intro_flow_demo_exit),
  );

  void _changeTurn(_Turn turn) => setState(() => _turn = turn);
}

class const _DemoBody({
  required final _Turn turn,
  required final ValueChanged<_Turn> onChange,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _DemoTranscript(turn: turn),
      _DemoActions(turn: turn, onChange: onChange),
    ],
    spacing: .md,
    crossAxisAlignment: .stretch,
  );
}

class const _DemoTranscript({required final _Turn turn})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      const TextLocale(LocaleKeys.intro_flow_demo_notice),
      const _DemoAgent(),
      if (turn == .draft) TextLocale(_replyFor(turn)),
      const _DemoQuestion(),
      if (turn != .draft) _DemoReply(turn: turn),
    ],
    spacing: .md,
    crossAxisAlignment: .stretch,
  );
}

class const _DemoAgent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const AuraText(
    child: TextLocale(LocaleKeys.intro_flow_demo_agent),
    style: .bodyLarge,
  );
}

class const _DemoQuestion() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const AuraCard(
    child: TextLocale(LocaleKeys.intro_flow_demo_question),
    style: .border,
  );
}

class const _DemoReply({required final _Turn turn}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Semantics(child: TextLocale(_replyFor(turn)), liveRegion: true);
}

class const _DemoActions({
  required final _Turn turn,
  required final ValueChanged<_Turn> onChange,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (turn) {
    .draft => _DemoActionButton(
      onPressed: () => onChange(.approval),
      child: const TextLocale(LocaleKeys.intro_flow_demo_send),
    ),
    .approval => _ApprovalActions(onChange: onChange),
    .allowed || .declined => _DemoActionButton(
      onPressed: () => onChange(.draft),
      child: const TextLocale(LocaleKeys.intro_flow_demo_retry),
      variant: .outlined,
    ),
  };
}

class const _ApprovalActions({required final ValueChanged<_Turn> onChange})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _DemoActionButton(
        onPressed: () => onChange(.allowed),
        child: const TextLocale(LocaleKeys.intro_flow_demo_allow),
      ),
      _DemoActionButton(
        onPressed: () => onChange(.declined),
        child: const TextLocale(LocaleKeys.intro_flow_demo_deny),
        variant: .outlined,
      ),
    ],
    spacing: .sm,
    crossAxisAlignment: .stretch,
  );
}

class const _DemoActionButton({
  required final VoidCallback onPressed,
  required final Widget child,
  final AuraButtonVariant variant = .primary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      AuraButton(onPressed: onPressed, child: child, variant: variant);
}
