// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// Design tokens for the Aura AI Assistant design system.
///
/// Color, motion, elevation, and layout raw tokens live here as static
/// consts. Spacing, border radius, and typography values are intentionally
/// absent. They are theme-owned (see AuraTheme in `aura_theme.dart`) so a
/// subtree `Theme` override can rescale them. Call sites select them via the
/// AuraSpacing / AuraBorderRadius enums (and AuraTextStyle for type).
class DesignTokens._();

/// Hue color values for semantic colors.
///
/// These values are the hue components (in degrees) extracted from the
/// semantic brand colors defined in the design system. The original colors
/// are specified as hex/ARGB values in [DesignColors] (for example, the
/// success, error, warning, and info semantic colors), then converted to an
/// HSL/HSB color space and the resulting hue channel is recorded here.
///
/// When updating any of the underlying semantic colors in the design system,
/// recalculate these hue values using the same conversion process instead of
/// choosing arbitrary numbers, to keep the token set consistent and
/// traceable back to the source design.
class HueColorValues._() {
  /// Hue value (in degrees) for the success semantic color (green range).
  static const double success = 149.04;

  /// Hue value (in degrees) for the error semantic color (red range).
  static const double error = 25.33;

  /// Hue value (in degrees) for the warning semantic color (yellow/orange range).
  static const double warning = 70.08;

  /// Hue value (in degrees) for the info semantic color (blue/purple range).
  static const double info = 259.32;
}

/// Color tokens based on the design system specification.
///
/// Provides a comprehensive color palette including primary, secondary,
/// accent, neutral, and semantic colors for consistent UI design.
class DesignColors._() {
  // Primary colors.

  /// Main primary color for primary actions and branding.
  static const Color primaryBase = .new(0xFF0F766E);

  /// Lighter shade of primary color for hover states and highlights.
  static const Color primaryLight = .new(0xFF5EEAD4);

  /// Darker shade of primary color for pressed states and emphasis.
  static const Color primaryDark = .new(0xFF134E4A);

  /// Contrast color for text and icons on primary backgrounds.
  static const Color primaryContrast = .new(0xFFFFFFFF);

  // Secondary colors.

  /// Main secondary color for secondary actions and accents.
  static const Color secondaryBase = .new(0xFFBE123C);

  /// Lighter shade of secondary color for hover states.
  static const Color secondaryLight = .new(0xFFFDA4AF);

  /// Darker shade of secondary color for pressed states.
  static const Color secondaryDark = .new(0xFF881337);

  /// Contrast color for text and icons on secondary backgrounds.
  static const Color secondaryContrast = .new(0xFFFFFFFF);

  // Accent colors.

  /// Main accent color for special highlights and features.
  static const Color accentBase = .new(0xFFB45309);

  /// Lighter shade of accent color for hover states.
  static const Color accentLight = .new(0xFFFBBF24);

  /// Darker shade of accent color for pressed states.
  static const Color accentDark = .new(0xFF78350F);

  /// Contrast color for text and icons on accent backgrounds.
  static const Color accentContrast = .new(0xFFFFFFFF);

  // Neutral colors.

  /// Very light neutral color for backgrounds and subtle dividers.
  static const Color neutral50 = .new(0xFFF8FAFC);

  /// Light neutral color for card backgrounds and subtle borders.
  static const Color neutral100 = .new(0xFFF1F5F9);

  /// Light-medium neutral for disabled states and subtle fills.
  static const Color neutral200 = .new(0xFFE2E8F0);

  /// Medium-light neutral for borders and subtle text.
  static const Color neutral300 = .new(0xFFCBD5E1);

  /// Medium neutral for placeholder text and subtle icons.
  static const Color neutral400 = .new(0xFF94A3B8);

  /// Medium-dark neutral for secondary text and icons.
  static const Color neutral500 = .new(0xFF64748B);

  /// Dark neutral for tertiary text and muted elements.
  static const Color neutral600 = .new(0xFF475569);

  /// Darker neutral for inactive states and subtle backgrounds.
  static const Color neutral700 = .new(0xFF334155);

  /// Very dark neutral for dark mode backgrounds and heavy text.
  static const Color neutral800 = .new(0xFF1E293B);

  /// Darkest neutral for primary text in dark mode.
  static const Color neutral900 = .new(0xFF0F172A);

  // Semantic colors.

  /// Transparent color.
  static const Color transparent = .new(0x00000000);
}

/// Border width tokens for consistent border styling.
///
/// All values are in logical pixels, providing a scale from subtle to
/// prominent borders.
class DesignBorderWidth._() {
  /// Thin border width (1px) for subtle dividers and outlines.
  static const double thin = 1;

  /// Medium border width (2px) for standard borders and emphasis.
  static const double medium = 2;

  /// Thick border width (4px) for prominent borders and focus states.
  static const double thick = 4;
}

/// Elevation tokens for consistent shadow depth and layering.
///
/// Values represent the elevation height in logical pixels for shadow effects.
class DesignElevation._() {
  /// No elevation for flat elements and backgrounds.
  static const double none = 0;

  /// Small elevation (1px) for subtle depth and hover states.
  static const double sm = 1;

  /// Medium elevation (4px) for cards and standard components.
  static const double md = 4;

  /// Large elevation (8px) for floating elements and dropdowns.
  static const double lg = 8;

  /// Extra large elevation (16px) for modals and prominent overlays.
  static const double xl = 16;
}

/// Animation duration tokens for consistent motion timing.
///
/// Provides standard durations for different animation speeds and transitions.
class DesignDuration._() {
  /// Fast animation duration (150ms) for quick transitions and
  /// micro-interactions.
  static const Duration fast = .new(milliseconds: 150);

  /// Normal animation duration (200ms) for standard transitions and
  /// state changes.
  static const Duration normal = .new(milliseconds: 200);

  /// Slow animation duration (300ms) for deliberate animations and
  /// page transitions.
  static const Duration slow = .new(milliseconds: 300);
}

/// Opacity levels for state layers, tints, and de-emphasized content.
class DesignOpacity._() {
  /// Hover and pressed state layers.
  static const double hover = 0.08;

  /// Tinted backgrounds.
  static const double tint = 0.12;

  /// Soft outlines and dividers.
  static const double outline = 0.24;

  /// Disabled content.
  static const double disabled = 0.6;

  /// Secondary content.
  static const double muted = 0.75;
}

/// Widths of the app's recurring layout regions, in logical pixels.
class DesignLayout._() {
  /// Confirmation and single-field dialogs.
  static const double dialogSmall = 400;

  /// Form dialogs.
  static const double dialogMedium = 480;

  /// Dialogs holding lists or previews.
  static const double dialogLarge = 560;

  /// Widest readable page content.
  static const double contentMaxWidth = 840;

  /// Navigation sidebar.
  static const double sidebarWidth = 260;

  /// Master pane beside a detail view.
  static const double masterPaneWidth = 180;
}

/// Breakpoint tokens for responsive design.
///
/// All values are in logical pixels, defining screen width thresholds
/// for responsive layout adjustments.
class DesignBreakpoints._() {
  /// Compact breakpoint (600px) below which layouts use a single column.
  static const double compact = 600;

  /// Small breakpoint (640px) for mobile devices and narrow screens.
  static const double sm = 640;

  /// Medium breakpoint (768px) for tablets and medium screens.
  static const double md = 768;

  /// Large breakpoint (1024px) for desktop screens and wide displays.
  static const double lg = 1024;

  /// Extra large breakpoint (1280px) for large desktop screens.
  static const double xl = 1280;

  /// 2X large breakpoint (1536px) for ultra-wide displays and large monitors.
  static const double xl2 = 1536;
}

/// Input size tokens for consistent form input dimensions and spacing.
///
/// Defines heights and padding for small, medium, and large input variants.
class DesignInputSizes._() {
  /// Small input height (48px) for compact input fields.
  static const double heightSm = 48;

  /// Medium input height (56px) for standard input fields.
  static const double heightMd = 56;

  /// Large input height (64px) for prominent input fields.
  static const double heightLg = 64;

  /// Small input padding for compact input fields.
  static const EdgeInsets paddingSm = .symmetric(vertical: 6, horizontal: 8);

  /// Medium input padding for standard input fields.
  static const EdgeInsets paddingMd = .symmetric(vertical: 8, horizontal: 12);

  /// Large input padding for prominent input fields.
  static const EdgeInsets paddingLg = .symmetric(vertical: 12, horizontal: 16);
}

/// Shadow tokens for consistent elevation and depth effects.
///
/// Provides predefined BoxShadow objects for different elevation levels
/// and visual effects.
class DesignShadows._() {
  /// Small shadow for subtle elevation and hover states.
  static const BoxShadow sm = .new(
    color: Color(0x0D000000),
    offset: Offset(0, 1),
    blurRadius: 2,
  );

  /// Medium shadow for cards and standard components.
  static const BoxShadow md = .new(
    color: Color(0x1A000000),
    offset: Offset(0, 4),
    blurRadius: 6,
    spreadRadius: -1,
  );

  /// Large shadow for floating elements and dropdowns.
  static const BoxShadow lg = .new(
    color: Color(0x1A000000),
    offset: Offset(0, 10),
    blurRadius: 15,
    spreadRadius: -3,
  );

  /// Extra large shadow for modals and prominent overlays.
  static const BoxShadow xl = .new(
    color: Color(0x1A000000),
    offset: Offset(0, 20),
    blurRadius: 25,
    spreadRadius: -5,
  );

  /// Inner shadow for inset effects and depth.
  static const BoxShadow inner = .new(
    color: Color(0x0F000000),
    offset: Offset(0, 2),
    blurRadius: 4,
  );

  /// Neutral elevation for legacy glass surfaces.
  static const BoxShadow glass = lg;
}

/// Spacing selector for layout gaps, padding, and sizing.
///
/// Selects a value from the theme-owned spacing scale
/// (`AuraTheme.spacing`, resolved via `context.auraTheme.fromSpacing`), so a
/// subtree `Theme` override can rescale spacing. Values are NOT on this enum.
enum AuraSpacing {
  /// No spacing.
  none,

  /// Extra small spacing.
  xs,

  /// Small spacing.
  sm,

  /// Between small and medium spacing.
  smd,

  /// Medium spacing.
  md,

  /// Large spacing.
  lg,

  /// Extra large spacing.
  xl,

  /// 2X extra large spacing.
  xl2,

  /// 3X extra large spacing.
  xl3,
}

/// Border radius selector for corner rounding.
///
/// Selects a value from the theme-owned border-radius scale
/// (`AuraTheme.borderRadius`, resolved via `fromBorderRadius`), so a subtree
/// `Theme` override can rescale rounding. Values are NOT on this enum.
enum AuraBorderRadius {
  /// No border radius for sharp corners and square elements.
  none,

  /// Small border radius for subtle rounding.
  sm,

  /// Between small and medium border radius.
  smd,

  /// Medium border radius for standard button rounding.
  md,

  /// Large border radius for card and container rounding.
  lg,

  /// Extra large border radius for prominent rounded elements.
  xl,

  /// 2X extra large border radius for sheets and bubbles.
  xl2,

  /// Full border radius for perfectly circular elements.
  full,
}

/// User-selectable tint options.
enum AuraTint {
  /// Primary.
  primary,

  /// Secondary option.
  secondary,

  /// Tertiary option.
  tertiary,

  /// Error option.
  error,

  /// Success option (semantic).
  success,

  /// Warning option (semantic).
  warning,

  /// Info option (semantic).
  info,
}
