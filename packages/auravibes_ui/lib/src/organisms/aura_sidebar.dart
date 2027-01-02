// Required: Existing test and UI helpers keep compact return flow.
// Required: Component callbacks stay colocated with UI state.
// Required: UI components keep related private widgets together.

import 'package:auravibes_ui/src/atoms/atoms.dart';
import 'package:auravibes_ui/src/tokens/tokens.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';

/// A generic sidebar organism component that provides navigation functionality.
///
/// This component handles the visual presentation of the sidebar including
/// customizable header, navigation items, and footer sections. It is designed
/// to be a pure UI component that receives all necessary data and callbacks.
class AuraSidebar extends StatelessWidget {
  static const _shadowAlpha = 0.1;
  static const _shadowOffset = 2.0;
  static const _shadowBlurRadius = 8.0;

  /// Creates a Aura sidebar organism.
  const new({
    required this.navigationItems,
    required this.onNavigationTap,
    this.isExpanded = true,
    this.expansionProgress,
    this.selectedIndex = 0,
    this.header,
    this.middleSection,
    this.footer,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Whether the sidebar is currently expanded.
  final bool isExpanded;

  /// Current expansion transition, from zero (compact) to one (expanded).
  /// Defaults to the settled state when no transition is supplied.
  final double? expansionProgress;

  /// List of navigation items to display.
  final List<AuraNavigationData> navigationItems;

  /// Index of the currently selected navigation item.
  final int selectedIndex;

  /// Callback when a navigation item is tapped.
  final void Function(int value) onNavigationTap;

  /// Optional header widget to display at the top of the sidebar.
  final Widget? header;

  /// Optional middle section widget to display between
  /// main navigation and footer.
  final Widget? middleSection;

  /// Optional footer widget to display at the bottom of the sidebar.
  final Widget? footer;

  /// Insets sidebar content while leaving its surface full bleed.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => _SidebarExpansion(
    progress: (expansionProgress ?? (isExpanded ? 1.0 : 0.0)).clamp(0.0, 1.0),
    animated: expansionProgress != null,
    child: _AuraSidebarShell(sidebar: this),
  );
}

class const _SidebarExpansion({
  required final double progress,
  required final bool animated,
  required super.child,
}) extends InheritedWidget {
  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_SidebarExpansion>()
          ?.progress ??
      (throw FlutterError('No sidebar expansion scope found in context.'));

  static bool isAnimated(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_SidebarExpansion>()
          ?.animated ??
      false;

  @override
  bool updateShouldNotify(_SidebarExpansion oldWidget) =>
      progress != oldWidget.progress || animated != oldWidget.animated;
}

/// Represents a navigation item in the sidebar.
///
/// This can be reused across multiple navigation components like
/// [AuraSidebar].
class AuraNavigationData {
  /// Creates a navigation item.
  const new({
    required this.icon,
    required this.label,
    this.footer = false,
    this.semanticLabel,
  });

  /// Icon to display for the navigation item.
  final Widget icon;

  /// Label text for the navigation item.
  final Widget label;

  /// Whether this item belongs to the footer section.
  final bool footer;

  /// An accessibility label for this navigation item.
  final String? semanticLabel;

  /// Whether this item provides an accessibility label.
  bool hasSemanticLabel() => semanticLabel != null;
}

class const _AuraSidebarShell({required final AuraSidebar sidebar})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: sidebar.padding,
    decoration: _sidebarDecoration(
      context.auraColors,
      Directionality.of(context) == TextDirection.ltr,
    ),
    width: sidebar.isExpanded ? 280 : 80,
    child: _AuraSidebarContent(sidebar),
  );
}

BoxDecoration _sidebarDecoration(AuraColorScheme colors, bool isLtr) =>
    BoxDecoration(
      color: colors.surface,
      border: BorderDirectional(end: .new(color: colors.outline)),
      boxShadow: [
        BoxShadow(
          color: colors.shadow.withValues(alpha: AuraSidebar._shadowAlpha),
          offset: .new(
            isLtr ? AuraSidebar._shadowOffset : -AuraSidebar._shadowOffset,
            0,
          ),
          blurRadius: AuraSidebar._shadowBlurRadius,
        ),
      ],
    );

class _AuraSidebarContent extends StatelessWidget {
  new(AuraSidebar sidebar)
    : _child = Column(
        children: [
          _AuraSidebarHeader(child: sidebar.header),
          Expanded(
            child: _AuraSidebarBody(
              navigationItems: sidebar.navigationItems,
              selectedIndex: sidebar.selectedIndex,
              onNavigationTap: sidebar.onNavigationTap,
              isExpanded: sidebar.isExpanded,
              middleSection: sidebar.middleSection,
            ),
          ),
          _AuraSidebarFooterNavigation(
            navigationItems: sidebar.navigationItems,
            selectedIndex: sidebar.selectedIndex,
            onNavigationTap: sidebar.onNavigationTap,
            isExpanded: sidebar.isExpanded,
          ),
          if (sidebar.footer case final value?)
            _AuraSidebarFooter(child: value),
        ],
      );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;
}

class const _AuraSidebarFooterNavigation({
  required final List<AuraNavigationData> navigationItems,
  required final int selectedIndex,
  required final void Function(int value) onNavigationTap,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _AuraSidebarNavigation(
    navigationItems: navigationItems,
    selectedIndex: selectedIndex,
    onNavigationTap: onNavigationTap,
    isExpanded: isExpanded,
    footer: true,
  );
}

class const _AuraSidebarHeader({required final Widget? child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      child ?? const AuraSizedBox(height: .lg);
}

class const _AuraSidebarBody({
  required final List<AuraNavigationData> navigationItems,
  required final int selectedIndex,
  required final void Function(int value) onNavigationTap,
  required final bool isExpanded,
  final Widget? middleSection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    children: [
      _AuraSidebarNavigation(
        navigationItems: navigationItems,
        selectedIndex: selectedIndex,
        onNavigationTap: onNavigationTap,
        isExpanded: isExpanded,
      ),
      ?middleSection,
    ],
  );
}

class const _AuraSidebarFooter({required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(context.auraTheme.fromSpacing(.sm)),
      child: child,
    );
  }
}

class const _AuraSidebarNavigation({
  required final List<AuraNavigationData> navigationItems,
  required final int selectedIndex,
  required final void Function(int value) onNavigationTap,
  required final bool isExpanded,
  final bool footer = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        navigationItems.length,
        _buildNavigationItem,
      ).whereType<Widget>().toList(),
    );
  }

  Widget? _buildNavigationItem(int index) {
    final item = navigationItems[index];
    if (item.footer != footer) return null;

    return _AuraSidebarNavigationItem(
      item: item,
      isExpanded: isExpanded,
      onTap: () => onNavigationTap(index),
      selected: index == selectedIndex,
    );
  }
}

class _AuraSidebarNavigationItem extends StatelessWidget {
  new({
    required AuraNavigationData item,
    required bool isExpanded,
    required VoidCallback onTap,
    required bool selected,
  }) : _child = AuraPadding(
         child: _AuraSidebarItem(
           item: item,
           isExpanded: isExpanded,
           onTap: onTap,
           selected: selected,
         ),
         padding: const .symmetric(horizontal: .sm, vertical: .xs),
       );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;
}

class const _AuraSidebarItem({
  required final AuraNavigationData item,
  required final bool isExpanded,
  required final VoidCallback onTap,
  final bool selected = false,
}) extends StatelessWidget {
  static const _selectedAlpha = 0.1;

  @override
  Widget build(BuildContext context) => _AuraSidebarItemButton(
    item: item,
    isExpanded: isExpanded,
    onTap: onTap,
    selected: selected,
    colors: context.auraColors,
    borderRadius: AuraCornerRadiusScope.resolve(context, fallback: .xl),
  );
}

class _AuraSidebarItemButton extends StatelessWidget {
  new({
    required this.item,
    required this.isExpanded,
    required VoidCallback onTap,
    required bool selected,
    required AuraColorScheme colors,
    required double borderRadius,
  }) : _child = Semantics(
         child: AuraPressable(
           child: ExcludeSemantics(
             excluding: item.semanticLabel != null,
             child: _AuraSidebarItemView(
               item: item,
               isExpanded: isExpanded,
               selected: selected,
             ),
           ),
           color: colors.primary,
           decoration: BoxDecoration(
             color: selected
                 ? colors.primary.withValues(
                     alpha: _AuraSidebarItem._selectedAlpha,
                   )
                 : null,
             borderRadius: BorderRadius.all(.circular(borderRadius)),
           ),
           onPressed: onTap,
           semanticLabel: item.semanticLabel,
         ),
         selected: selected,
       );

  final AuraNavigationData item;
  final bool isExpanded;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = item.semanticLabel;
    if (isExpanded || semanticLabel == null || semanticLabel.isEmpty) {
      return _child;
    }

    return AuraTooltip(message: semanticLabel, child: _child);
  }
}

class const _AuraSidebarItemView({
  required final AuraNavigationData item,
  required final bool isExpanded,
  required final bool selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = _AuraSidebarItemContent(
      icon: item.icon,
      label: item.label,
      selected: selected,
      isExpanded: isExpanded,
    );
    if (isExpanded || item.semanticLabel != null) return content;

    return Stack(
      children: [
        content,
        Positioned.fill(child: _AuraSidebarHiddenLabel(label: item.label)),
      ],
    );
  }
}

class const _AuraSidebarHiddenLabel({required final Widget label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(opacity: 0, alwaysIncludeSemantics: true, child: label),
  );
}

class const _AuraSidebarItemContent({
  required final Widget icon,
  required final Widget label,
  required final bool selected,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraPadding(
    child: AuraText(
      child: _AuraSidebarItemTextStyle(
        selected: selected,
        child: _AuraSidebarAdaptiveItem(
          icon: icon,
          label: label,
          isExpanded: isExpanded,
        ),
      ),
      tint: selected ? AuraTint.primary : null,
    ),
    padding: .symmetric(
      horizontal: .md,
      vertical: context.auraTheme.interactionSizes.isCompact ? .xs : .sm,
    ),
  );
}

class const _AuraSidebarAdaptiveItem({
  required final Widget icon,
  required final Widget label,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _SidebarExpansion.isAnimated(context)
      ? _AuraSidebarItemLayout(icon: icon, label: label, isExpanded: isExpanded)
      : _AuraSidebarStaticItem(
          icon: icon,
          label: label,
          isExpanded: isExpanded,
        );
}

class const _AuraSidebarStaticItem({
  required final Widget icon,
  required final Widget label,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraRow(
    children: [
      icon,
      AuraFlexItem(child: isExpanded ? label : const SizedBox.shrink()),
    ],
    spacing: .sm,
  );
}

class const _AuraSidebarItemTextStyle({
  required final bool selected,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    // Weight marks selection without relying on color.
    style: .new(
      fontWeight: selected
          ? context.auraTheme.typography.fontWeightSemibold
          : null,
    ),
    child: child,
  );
}

class const _AuraSidebarItemLayout({
  required final Widget icon,
  required final Widget label,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      _AuraSidebarAnimatedIcon(icon: icon),
      const _AuraSidebarAnimatedGap(),
      Expanded(
        child: _AuraSidebarAnimatedLabel(label: label, isExpanded: isExpanded),
      ),
    ],
  );
}

class const _AuraSidebarAnimatedGap() extends StatelessWidget {
  static const _expandedGap = 8.0;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: _expandedGap * _SidebarExpansion.of(context));
}

class const _AuraSidebarAnimatedIcon({required final Widget icon})
    extends StatelessWidget {
  static const _compactIconInset = 8.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(
      start: _compactIconInset * (1 - _SidebarExpansion.of(context)),
    ),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: icon,
    ),
  );
}

class const _AuraSidebarAnimatedLabel({
  required final Widget label,
  required final bool isExpanded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: const _SidebarLabelClipper(),
    child: Opacity(
      opacity: _SidebarExpansion.of(context),
      child: ExcludeSemantics(
        excluding: !isExpanded,
        child: _AuraSidebarLabelLayout(label: label),
      ),
    ),
  );
}

class const _SidebarLabelClipper() extends CustomClipper<Rect> {
  static const _glyphOverhang = 1.0;

  @override
  Rect getClip(Size size) =>
      .fromLTRB(-_glyphOverhang, 0, size.width + _glyphOverhang, size.height);

  @override
  bool shouldReclip(_SidebarLabelClipper oldClipper) => false;
}

class const _AuraSidebarLabelLayout({required final Widget label})
    extends StatelessWidget {
  static const _minimumLabelWidth = 200.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _AuraSidebarLabelOverflow(
      label: label,
      width: constraints.maxWidth.clamp(_minimumLabelWidth, double.infinity),
    ),
  );
}

class const _AuraSidebarLabelOverflow({
  required final Widget label,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OverflowBox(
    alignment: .centerStart,
    minWidth: width,
    maxWidth: width,
    fit: .deferToChild,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: label,
    ),
  );
}
