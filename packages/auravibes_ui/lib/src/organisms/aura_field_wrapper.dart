// Required: Existing test and UI helpers keep compact return flow.

import 'package:auravibes_ui/src/atoms/aura_corner_radius_scope.dart';
import 'package:auravibes_ui/src/atoms/aura_field_label.dart';
import 'package:auravibes_ui/src/atoms/aura_pressable.dart';
import 'package:auravibes_ui/src/atoms/aura_sized_box.dart';
import 'package:auravibes_ui/src/molecules/aura_field_hint.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:auravibes_ui/src/tokens/design_tokens.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A customizable field wrapper component following the Aura design system.
///
/// This wrapper provides consistent visual styling for all input components
/// with borders, background colors, focus states, and error handling.
class AuraFieldWrapper extends StatefulWidget {
  /// Creates a Aura field wrapper.
  const new({
    required this.child,
    super.key,
    this.label,
    this.hint,
    this.error,
    this.isRequired = false,
    this.state = AuraFieldState.normal,
    this.isEnabled = true,
    this.isReadOnly = false,
    this.isFocused = false,
    this.onTap,
    this.onFocusChange,
    this.identifier,
    this.semanticLabel,
    this.semanticDescription,
  });

  /// The child widget to be wrapped (typically an input component).
  final Widget child;

  /// Optional label text to display above the field.
  final Widget? label;

  /// Optional hint text to display below the field.
  final Widget? hint;

  /// Optional error text to display below the field.
  final Widget? error;

  /// Whether the field is required.
  final bool isRequired;

  /// The visual state of the field.
  final AuraFieldState state;

  /// Whether the field is enabled.
  final bool isEnabled;

  /// Whether the field is read-only.
  final bool isReadOnly;

  /// Whether the field is currently focused.
  final bool isFocused;

  /// Callback when the field is tapped.
  final VoidCallback? onTap;

  /// Called when keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// An optional stable identifier for the interactive field surface.
  final String? identifier;

  /// A semantic label for the field for accessibility.
  final String? semanticLabel;

  /// A semantic description for the field for accessibility.
  final String? semanticDescription;

  @override
  State<AuraFieldWrapper> createState() => _AuraFieldWrapperState();
}

class _AuraFieldWrapperState extends State<AuraFieldWrapper> {
  static const _disabledAlpha = 0.5;
  @override
  Widget build(BuildContext context) => _AuraFieldWrapperView.fromField(
    context: context,
    field: widget,
    colors: context.auraColors,
  );
}

class _AuraFieldWrapperView extends StatelessWidget {
  const new({required this.label, required this.child});

  new fromField({
    required BuildContext context,
    required AuraFieldWrapper field,
    required AuraColorScheme colors,
  }) : this(
         label: field.semanticLabel,
         child: _AuraFieldWrapperBody(
           children: [
             _AuraFieldWrapperLabel(field: field),
             _AuraFieldWrapperInputData.fromContext(
               context: context,
               field: field,
               colors: colors,
             ),
             _AuraFieldWrapperSupportingContent(field: field),
           ],
         ),
       );

  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(child: child, label: label);
}

class const _AuraFieldWrapperBody({required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    crossAxisAlignment: .start,
    children: children,
  );
}

class const _AuraFieldWrapperLabel({required final AuraFieldWrapper field})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = field.label;
    if (label == null) return const SizedBox.shrink();

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        AuraFieldLabel(child: label, isRequired: field.isRequired),
        const AuraSizedBox(height: .xs),
      ],
    );
  }
}

class const _AuraFieldWrapperSupportingContent({
  required final AuraFieldWrapper field,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (field.hint == null && field.error == null) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        const AuraSizedBox(height: .xs),
        AuraFieldHint(text: field.hint, error: field.error),
      ],
    );
  }
}

class _AuraFieldWrapperInputData extends StatelessWidget {
  const new({
    required this.child,
    required this.color,
    required this.decoration,
    required this.identifier,
    required this.onPressed,
    required this.onFocusChange,
  });

  new fromContext({
    required BuildContext context,
    required AuraFieldWrapper field,
    required AuraColorScheme colors,
  }) : this(
         child: CustomPaint(
           foregroundPainter: _FieldStatusFocusPainter(
             visible:
                 field.isEnabled && field.isFocused && field.state != .normal,
             color: colors.primary,
             radius: _fieldBorderRadius(context).topLeft.x,
           ),
           child: AnimatedContainer(
             decoration: _fieldInputDecoration(
               _fieldBorderColor(field, colors),
               _fieldBorderRadius(context),
             ),
             foregroundDecoration: _fieldEmphasisDecoration(
               field,
               colors,
               _fieldBorderRadius(context),
             ),
             child: field.child,
             duration: DesignDuration.normal,
           ),
         ),
         color: colors.primary,
         decoration: _fieldSurfaceDecoration(
           _fieldBackgroundColor(field, colors),
           _fieldBorderRadius(context),
         ),
         identifier: field.identifier,
         onPressed: field.isEnabled ? field.onTap : null,
         onFocusChange: field.onFocusChange,
       );

  final Widget child;
  final Color color;
  final BoxDecoration decoration;
  final String? identifier;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onFocusChange;

  @override
  Widget build(BuildContext context) => AuraPressable(
    child: child,
    // Clipping would cut the field's tap area down to the drawn shell.
    clipBehavior: .none,
    color: color,
    decoration: decoration,
    onPressed: onPressed,
    onFocusChange: onFocusChange,
    identifier: identifier,
  );
}

Color _fieldBackgroundColor(AuraFieldWrapper field, AuraColorScheme colors) {
  if (!field.isEnabled) {
    return colors.surfaceVariant.withValues(
      alpha: _AuraFieldWrapperState._disabledAlpha,
    );
  }
  if (field.isReadOnly) return colors.surfaceVariant;

  return colors.surface;
}

Color _fieldBorderColor(AuraFieldWrapper field, AuraColorScheme colors) {
  if (!field.isEnabled) return colors.outlineVariant;

  return switch (field.state) {
    .normal => field.isFocused ? colors.primary : colors.outline,
    .success => colors.success,
    .warning => colors.warning,
    .error => colors.error,
  };
}

BoxDecoration _fieldEmphasisDecoration(
  AuraFieldWrapper field,
  AuraColorScheme colors,
  BorderRadius borderRadius,
) {
  if (!_fieldHasEmphasis(field)) {
    // Keep the decoration mounted so focus changes preserve the input state.
    return const BoxDecoration();
  }

  return BoxDecoration(
    border: Border.all(
      color: field.state == .error ? colors.error : colors.primary,
      width: DesignBorderWidth.medium,
    ),
    borderRadius: borderRadius,
  );
}

bool _fieldHasEmphasis(AuraFieldWrapper field) =>
    field.isEnabled &&
    (field.state == .error || (field.isFocused && field.state == .normal));

class const _FieldStatusFocusPainter({
  required final bool visible,
  required final Color color,
  required final double radius,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final rect = (Offset.zero & size).deflate(DesignBorderWidth.thick);
    if (rect.isEmpty) return;
    canvas.drawRRect(_fieldFocusShape(rect, radius), _fieldFocusPaint(color));
  }

  @override
  bool shouldRepaint(_FieldStatusFocusPainter oldDelegate) =>
      visible != oldDelegate.visible ||
      color != oldDelegate.color ||
      radius != oldDelegate.radius;
}

RRect _fieldFocusShape(Rect rect, double radius) => .fromRectAndRadius(
  rect,
  .circular((radius - DesignBorderWidth.thick).clamp(0, double.infinity)),
);

Paint _fieldFocusPaint(Color color) => Paint()
  ..color = color
  ..style = .stroke
  ..strokeWidth = DesignBorderWidth.medium;

BorderRadius _fieldBorderRadius(BuildContext context) => BorderRadius.all(
  .circular(AuraCornerRadiusScope.resolve(context, fallback: .xl)),
);

BoxDecoration _fieldSurfaceDecoration(
  Color backgroundColor,
  BorderRadius borderRadius,
) => BoxDecoration(color: backgroundColor, borderRadius: borderRadius);

BoxDecoration _fieldInputDecoration(
  Color borderColor,
  BorderRadius borderRadius,
) => BoxDecoration(
  border: Border.all(color: borderColor),
  borderRadius: borderRadius,
);

/// The visual state of a [AuraFieldWrapper].
enum AuraFieldState {
  /// Normal state.
  normal,

  /// Success state (green border).
  success,

  /// Warning state (yellow border).
  warning,

  /// Error state (red border).
  error,
}
