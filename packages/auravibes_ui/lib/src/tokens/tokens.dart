/// Design tokens for the Aura AI Assistant design system.
///
/// This library provides access to all design tokens including colors,
/// typography, spacing, and other design properties that ensure consistency
/// across the application.
library;

export 'package:auravibes_ui/src/colors/aura_brightness.dart'
    show AuraBrightness, AuraComputedColor;
export 'package:auravibes_ui/src/colors/aura_color_range.dart'
    show AuraColorRange;
export 'package:auravibes_ui/src/colors/value_color.dart' show OKLCHColor;

export 'aura_computed_color_scheme.dart' show AuraComputedColorScheme;
export 'aura_theme.dart'
    show
        AuraAnimationTheme,
        AuraBorderRadiusScale,
        AuraColorScheme,
        AuraInteractionSizeScale,
        AuraSpacingScale,
        AuraTheme,
        AuraThemeExtension,
        AuraThemeScope,
        AuraTypographyScale;
export 'design_tokens.dart'
    show
        AuraBorderRadius,
        AuraSpacing,
        AuraTint,
        DesignBorderWidth,
        DesignBreakpoints,
        DesignColors,
        DesignDuration,
        DesignElevation,
        DesignLayout,
        DesignOpacity,
        DesignShadows,
        DesignTokens;
