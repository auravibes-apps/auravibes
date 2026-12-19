import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:auravibes_ui/src/tokens/design_tokens.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A custom tooltip widget that follows the Aura design system.
///
/// This tooltip uses Flutter's native tooltip behavior with Aura styling.
///
/// Example:
/// ```dart
/// AuraTooltip(
///   message: 'This is a helpful tip',
///   child: IconButton(
///     icon: Icon(Icons.info),
///     onPressed: () {},
///   ),
/// )
/// ```
class AuraTooltip extends StatefulWidget {
  static const _verticalPadding = 4.0;
  static const _horizontalPadding = 8.0;
  static const _cornerRadius = 8.0;
  static const _shadowOffset = 2.0;
  static const _shadowAlpha = 0.15;
  static const _fontSize = 12.0;

  /// Creates an Aura tooltip.
  const new({
    required this.message,
    required this.child,
    super.key,
    this.tint = AuraTint.primary,
    this.showDuration = const Duration(seconds: 2),
    this.waitDuration = Duration.zero,
    this.preferBelow = true,
  });

  /// The text to display in the tooltip.
  final String message;

  /// The widget that triggers the tooltip.
  final Widget child;

  /// The tint for the tooltip background.
  /// Defaults to [AuraTint.primary].
  final AuraTint tint;

  /// The length of time that the tooltip is shown.
  /// Defaults to 2 seconds.
  final Duration showDuration;

  /// The length of time that a pointer must hover over the tooltip's
  /// widget before the tooltip will be shown.
  /// Defaults to [Duration.zero] (immediate).
  final Duration waitDuration;

  /// Whether the tooltip is displayed below the widget by default.
  /// Defaults to true.
  final bool preferBelow;

  @override
  State<AuraTooltip> createState() => _AuraTooltipState();
}

class _AuraTooltipState extends State<AuraTooltip> {
  final _tooltipKey = GlobalKey<TooltipState>();
  bool _hasFocus = false;
  bool _shownForFocus = false;

  EdgeInsets get _padding => const EdgeInsets.symmetric(
    vertical: AuraTooltip._verticalPadding,
    horizontal: AuraTooltip._horizontalPadding,
  );

  @override
  Widget build(BuildContext context) {
    final auraColors = context.auraColors;

    return Tooltip(
      key: _tooltipKey,
      message: widget.message,
      padding: _padding,
      preferBelow: widget.preferBelow,
      decoration: _decoration(auraColors),
      textStyle: _textStyle(auraColors),
      waitDuration: widget.waitDuration,
      showDuration: widget.showDuration,
      child: _TooltipFocus(
        onFocusChange: _handleFocusChange,
        child: widget.child,
      ),
    );
  }

  void _handleFocusChange(bool hasFocus) {
    _hasFocus = hasFocus;
    if (!hasFocus) {
      if (_shownForFocus) {
        final _ = Tooltip.dismissAllToolTips();
      }
      _shownForFocus = false;

      return;
    }
    if (FocusManager.instance.highlightMode != FocusHighlightMode.traditional) {
      return;
    }
    // Let the previously focused tooltip dismiss before showing this one.
    WidgetsBinding.instance.addPostFrameCallback(_showFocusedTooltip);
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _showFocusedTooltip(Duration _) {
    if (!mounted || !_hasFocus) return;
    _shownForFocus = _tooltipKey.currentState?.ensureTooltipVisible() ?? false;
  }

  BoxDecoration _decoration(AuraColorScheme colors) => BoxDecoration(
    color: colors.colorFor(widget.tint),
    borderRadius: const BorderRadius.all(.circular(AuraTooltip._cornerRadius)),
    boxShadow: [_shadow(colors)],
  );

  BoxShadow _shadow(AuraColorScheme colors) => BoxShadow(
    color: colors.shadow.withValues(alpha: AuraTooltip._shadowAlpha),
    offset: const Offset(0, AuraTooltip._shadowOffset),
    blurRadius: AuraTooltip._cornerRadius,
  );

  TextStyle _textStyle(AuraColorScheme colors) => .new(
    color: colors.onTint(widget.tint),
    fontSize: AuraTooltip._fontSize,
    fontWeight: FontWeight.w500,
  );
}

class _TooltipFocus extends StatelessWidget {
  const new({required this.onFocusChange, required this.child});

  final ValueChanged<bool> onFocusChange;
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    child: child,
    onFocusChange: onFocusChange,
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
  );
}
