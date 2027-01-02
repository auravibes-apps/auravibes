// Required: Existing thresholds and limits use numeric values.
import 'dart:async';

import 'package:auravibes_app/features/chats/widgets/connector_write_result_notice.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const String _toolResponseCopyFailedKey =
    LocaleKeys.chats_screens_chat_conversation_tool_response_copy_failed;

/// A preview widget for tool call responses that shows a collapsed view.
///
/// Displays up to 3 lines of the response text. If the content exceeds
/// 3 lines (considering line wraps), a "Show more" button appears that opens
/// the stored content in the sidebar.
class const ToolCallResponsePreview({
  /// The raw response content to display.
  required final String content,
  required final VoidCallback onShowMore,
  super.key,
  final bool showExpandButton = true,
  final String? inspectionStatus,
}) extends StatelessWidget {
  /// Maximum number of lines to show in the preview.
  static const int maxPreviewLines = 3;

  @override
  Widget build(BuildContext context) => _ToolCallResponsePreviewLayout(
    content: content,
    showExpandButton: showExpandButton,
    inspectionStatus: inspectionStatus,
    onShowMore: onShowMore,
  );
}

class const _ToolCallResponsePreviewLayout({
  required final String content,
  required final bool showExpandButton,
  required final String? inspectionStatus,
  required final VoidCallback onShowMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: _buildPreviewContent);

  Widget _buildPreviewContent(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    return _ToolCallResponsePreviewContent(
      content: content,
      hasOverflow: _toolCallResponsePreviewHasOverflow(
        context,
        constraints,
        content,
      ),
      showExpandButton: showExpandButton,
      inspectionStatus: inspectionStatus,
      textStyle: _toolCallResponsePreviewTextStyle(context),
      onShowMore: onShowMore,
    );
  }
}

bool _toolCallResponsePreviewHasOverflow(
  BuildContext context,
  BoxConstraints constraints,
  String content,
) {
  if (_hasMoreThanPreviewLines(content)) return true;

  final textPainter = _toolCallResponsePreviewTextPainter(
    context,
    constraints,
    content,
  );
  final hasOverflow = textPainter.didExceedMaxLines;
  textPainter.dispose();

  return hasOverflow;
}

// Hard line breaks can prove overflow without measuring wrapped text.
bool _hasMoreThanPreviewLines(String content) {
  var start = 0;
  for (var line = 0; line < ToolCallResponsePreview.maxPreviewLines; line++) {
    final end = content.indexOf('\n', start);
    if (end == -1) return false;
    start = end + 1;
  }

  return start < content.length;
}

TextPainter _toolCallResponsePreviewTextPainter(
  BuildContext context,
  BoxConstraints constraints,
  String content,
) {
  final textStyle = _toolCallResponsePreviewTextStyle(context);

  return TextPainter(
    text: TextSpan(text: content, style: textStyle),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: ToolCallResponsePreview.maxPreviewLines,
  )..layout(maxWidth: constraints.maxWidth);
}

TextStyle _toolCallResponsePreviewTextStyle(BuildContext context) => .new(
  color: context.auraColors.onSurface.withValues(alpha: DesignOpacity.muted),
  fontSize: 13,
  height: 1.4,
);

class const _ToolCallResponsePreviewContent({
  required final String content,
  required final bool hasOverflow,
  required final bool showExpandButton,
  required final String? inspectionStatus,
  required final TextStyle textStyle,
  required final VoidCallback onShowMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      ConnectorWriteResultNotice(content: content),
      _ToolCallResponsePreviewText(content: content, textStyle: textStyle),
      if (content.isNotEmpty ||
          (showExpandButton && (hasOverflow || inspectionStatus != null)))
        _ToolCallResponseActions(
          content: content,
          hasOverflow: hasOverflow,
          showExpandButton: showExpandButton,
          inspectionStatus: inspectionStatus,
          onShowMore: onShowMore,
        ),
    ],
  );
}

class const _ToolCallResponseActions({
  required final String content,
  required final bool hasOverflow,
  required final bool showExpandButton,
  required final String? inspectionStatus,
  required final VoidCallback onShowMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.auraTheme.fromSpacing(.xs),
    runSpacing: context.auraTheme.fromSpacing(.xs),
    children: [
      if (content.isNotEmpty) _ToolCallResponseCopyButton(content: content),
      if ((hasOverflow || inspectionStatus != null) && showExpandButton)
        _ToolCallResponseExpandButton(onShowMore: onShowMore),
    ],
  );
}

class const _ToolCallResponsePreviewText({
  required final String content,
  required final TextStyle textStyle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      content,
      style: textStyle,
      overflow: .ellipsis,
      maxLines: ToolCallResponsePreview.maxPreviewLines,
    );
  }
}

class const _ToolCallResponseExpandButton({
  required final VoidCallback onShowMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.auraTheme.fromSpacing(.xs)),
    child: _ToolCallResponseExpandAction(onPressed: onShowMore),
  );
}

class const _ToolCallResponseExpandAction({
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: const AuraRow(
      children: [
        TextLocale(LocaleKeys.common_show_more),
        AuraIcon(Icons.open_in_new, size: .small, tint: .primary),
      ],
      spacing: .xs,
      mainAxisSize: .min,
    ),
    variant: .ghost,
    size: .small,
  );
}

class const _ToolCallResponseCopyButton({required final String content})
    extends StatefulWidget {
  @override
  State<_ToolCallResponseCopyButton> createState() =>
      _ToolCallResponseCopyButtonState();
}

class const _ToolCallResponseCopyAction({
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraIconButton(
    icon: icon,
    onPressed: onPressed,
    size: .small,
    tooltip: tooltip,
  );
}

class const _ToolCallResponseCopyFailureStatus() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.auraTheme.fromSpacing(.xs)),
    child: Semantics(
      child: const AuraText(
        child: TextLocale(_toolResponseCopyFailedKey),
        style: .bodySmall,
      ),
      liveRegion: true,
    ),
  );
}

class _ToolCallResponseCopyButtonState
    extends State<_ToolCallResponseCopyButton> {
  var _copied = false;
  var _copyFailed = false;
  var _copyAttempt = 0;
  Timer? _copyConfirmationTimer;
  int? _pendingConfirmationAttempt;
  String? _pendingConfirmationContent;

  IconData get _copyIcon => _copied ? Icons.check : Icons.copy_outlined;

  String get _copyTooltip =>
      (_copied
              ? LocaleKeys.chats_screens_chat_conversation_tool_response_copied
              : LocaleKeys.chats_screens_chat_conversation_copy_tool_response)
          .tr();

  @override
  void dispose() {
    _copyAttempt++;
    _copyConfirmationTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _ToolCallResponseCopyButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content == widget.content) return;

    _copyAttempt++;
    _copyConfirmationTimer?.cancel();
    _copyConfirmationTimer = null;
    _pendingConfirmationAttempt = null;
    _pendingConfirmationContent = null;
    _copied = false;
    _copyFailed = false;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.auraTheme.fromSpacing(.xs)),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        _ToolCallResponseCopyAction(
          icon: _copyIcon,
          tooltip: _copyTooltip,
          onPressed: () => unawaited(_copyResponse()),
        ),
        if (_copyFailed) const _ToolCallResponseCopyFailureStatus(),
      ],
    ),
  );

  Future<void> _copyResponse() async {
    final content = widget.content;
    if (content.isEmpty) return;

    final attempt = _beginCopyAttempt();
    if (!await _writeToClipboard(content, attempt)) return;

    _showCopyConfirmation(attempt, content);
  }

  int _beginCopyAttempt() {
    final attempt = ++_copyAttempt;
    _copyConfirmationTimer?.cancel();
    _copyConfirmationTimer = null;
    _pendingConfirmationAttempt = null;
    _pendingConfirmationContent = null;
    if (_copied || _copyFailed) {
      setState(() {
        _copied = false;
        _copyFailed = false;
      });
    }

    return attempt;
  }

  Future<bool> _writeToClipboard(String content, int attempt) async {
    try {
      await Clipboard.setData(.new(text: content));
    } on Object {
      if (!mounted || attempt != _copyAttempt || widget.content != content) {
        return false;
      }

      setState(() => _copyFailed = true);

      return false;
    }

    return mounted && attempt == _copyAttempt && widget.content == content;
  }

  void _showCopyConfirmation(int attempt, String content) {
    setState(() => _copied = true);
    _pendingConfirmationAttempt = attempt;
    _pendingConfirmationContent = content;
    _copyConfirmationTimer = .new(
      const Duration(seconds: 2),
      _clearCopyConfirmation,
    );
  }

  void _clearCopyConfirmation() {
    final attempt = _pendingConfirmationAttempt;
    final content = _pendingConfirmationContent;
    _pendingConfirmationAttempt = null;
    _pendingConfirmationContent = null;
    _copyConfirmationTimer = null;
    if (!mounted || attempt != _copyAttempt || widget.content != content) {
      return;
    }

    setState(() => _copied = false);
  }
}
