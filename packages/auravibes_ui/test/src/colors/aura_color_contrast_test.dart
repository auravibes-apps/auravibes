import 'package:auravibes_ui/src/colors/color_contrast.dart';
import 'package:auravibes_ui/src/tokens/aura_theme.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dark semantic colors remain readable on surfaces', () {
    final colors = AuraTheme.dark.colors;
    for (final foreground in [
      colors.error,
      colors.warning,
      colors.success,
      colors.info,
    ]) {
      for (final background in [
        colors.surface,
        colors.surfaceVariant,
        colors.background,
      ]) {
        expect(
          ColorContrast.wcagContrastRatio(foreground, background),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  test('light and dark foreground/background roles meet WCAG AA', () {
    final schemes = {
      'light': AuraTheme.light.colors,
      'dark': AuraTheme.dark.colors,
    };

    for (final entry in schemes.entries) {
      final colors = entry.value;
      final failures = <String>[];
      final pairs = <String, ({Color foreground, Color background})>{
        'primary': (foreground: colors.onPrimary, background: colors.primary),
        'secondary': (
          foreground: colors.onSecondary,
          background: colors.secondary,
        ),
        'tertiary': (
          foreground: colors.onTertiary,
          background: colors.tertiary,
        ),
        'error': (foreground: colors.onError, background: colors.error),
        'warning': (foreground: colors.onWarning, background: colors.warning),
        'success': (foreground: colors.onSuccess, background: colors.success),
        'info': (foreground: colors.onInfo, background: colors.info),
        'surface': (foreground: colors.onSurface, background: colors.surface),
        'surface variant': (
          foreground: colors.onSurfaceVariant,
          background: colors.surfaceVariant,
        ),
        'background': (
          foreground: colors.onBackground,
          background: colors.background,
        ),
      };

      for (final pair in pairs.entries) {
        final ratio = ColorContrast.wcagContrastRatio(
          pair.value.foreground,
          pair.value.background,
        );
        if (ratio < 4.5) failures.add('${pair.key}: $ratio');
      }

      expect(failures, isEmpty, reason: '${entry.key}: ${failures.join(', ')}');
    }
  });
}
