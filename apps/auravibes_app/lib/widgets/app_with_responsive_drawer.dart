import 'package:auravibes_app/features/chats/widgets/sidebar_conversations_widget.dart';
import 'package:auravibes_app/features/workspaces/widgets/workspace_selector.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/widgets/responsive_shell_layout.dart';
import 'package:auravibes_app/widgets/responsive_sliding_drawer_controller.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// App shell with a responsive navigation drawer.
class AppWithResponsiveDrawer extends StatefulWidget {
  /// Creates a responsive drawer app shell.
  const new({
    required this.child,
    required this.navigationItems,
    required this.onNavigationTap,
    required this.selectedIndex,
    required this.workspaceId,
    required this.canPopCurrentRoute,
    super.key,
  });

  /// Main content.
  final Widget child;

  /// Navigation items.
  final List<AuraNavigationData> navigationItems;

  /// Navigation callback.
  final void Function(int) onNavigationTap;

  /// Selected navigation index.
  final int selectedIndex;

  /// Workspace id.
  final String workspaceId;

  /// Whether the active app route has a page beneath it in its own navigator.
  final bool Function() canPopCurrentRoute;

  @override
  State<AppWithResponsiveDrawer> createState() =>
      _AppWithResponsiveDrawerState();
}

class _AppWithResponsiveDrawerState extends State<AppWithResponsiveDrawer> {
  final ResponsiveSlidingDrawerController _controller = .new();
  final GlobalKey _sidebarToggleKey = .new();
  GoRouter? _router;
  Uri? _previousRoute;
  bool? _isSidebarCompactOverride;

  GoRouter get _requiredRouter {
    final router = _router;
    if (router == null) throw StateError('_router is not initialized');

    return router;
  }

  bool get _isDarkMode => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    _router = .of(context);
    _previousRoute = _router?.routeInformationProvider.value.uri;
    _router?.routeInformationProvider.addListener(_onRouteChanged);
  }

  @override
  void dispose() {
    _router?.routeInformationProvider.removeListener(_onRouteChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ResponsiveDrawerView(state: this);

  void _onRouteChanged() {
    final currentRoute = _requiredRouter.routeInformationProvider.value.uri;
    if (currentRoute == _previousRoute) return;

    _controller.closeIfMobile();
    setState(() => _previousRoute = currentRoute);
  }

  void _toggleDesktopSidebar() {
    final width = MediaQuery.sizeOf(context).width;
    if (!ResponsiveShellLayout.isDesktop(width)) {
      return;
    }
    setState(
      () => _isSidebarCompactOverride =
          !(_isSidebarCompactOverride ??
              ResponsiveShellLayout.isCompactDesktop(width)),
    );
  }

  bool _isSidebarCompactAt(double width) =>
      _isSidebarCompactOverride ??
      ResponsiveShellLayout.isCompactDesktop(width);
}

class const _ResponsiveDrawerView({
  required final _AppWithResponsiveDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = ResponsiveShellLayout.isDesktop(width);
    final isCompact = isDesktop && state._isSidebarCompactAt(width);

    return _ResponsiveDrawerShell(
      state: state,
      isDesktop: isDesktop,
      isCompact: isCompact,
    );
  }
}

class _ResponsiveDrawerShell extends StatelessWidget {
  _ResponsiveDrawerShell({
    required this.state,
    required this.isDesktop,
    required bool isCompact,
  }) : _isCompact = isCompact,
       _drawer = _AppDrawerNavigation(
         state: state,
         isDesktop: isDesktop,
         isExpanded: !isCompact,
       ),
       _desktopBuilder = ((context, progress) => _AppDrawerNavigation(
         state: state,
         isDesktop: true,
         isExpanded: !isCompact,
         expansionProgress: progress,
       ));

  final _AppWithResponsiveDrawerState state;
  final bool isDesktop;
  final bool _isCompact;
  final Widget _drawer;
  final Widget Function(BuildContext, double) _desktopBuilder;

  @override
  Widget build(BuildContext context) => ResponsiveSlidingDrawer(
    drawer: _drawer,
    desktopDrawerBuilder: _desktopBuilder,
    body: _ResponsiveDrawerBody(state: state),
    isDarkMode: state._isDarkMode,
    controller: state._controller,
    initiallyOpen: isDesktop,
    isDesktopCompact: _isCompact,
    canPopCurrentRoute: state.widget.canPopCurrentRoute,
  );
}

class const _ResponsiveDrawerBody({
  required final _AppWithResponsiveDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ResponsiveSlidingDrawerProvider(
    controller: state._controller,
    child: state.widget.child,
  );
}

class const _AppDrawerNavigation({
  required final _AppWithResponsiveDrawerState state,
  required final bool isDesktop,
  required final bool isExpanded,
  final double expansionProgress = 1,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _AppDrawerSurface(
      state: state,
      isDesktop: isDesktop,
      isExpanded: isExpanded,
      expansionProgress: expansionProgress,
      padding: _safePadding(context),
    );
  }

  static EdgeInsetsDirectional _safePadding(BuildContext context) {
    final safePadding = MediaQuery.paddingOf(context)
        .resolve(Directionality.of(context));
    final isLtr = Directionality.of(context) == TextDirection.ltr;

    return EdgeInsetsDirectional.only(
      start: isLtr ? safePadding.left : safePadding.right,
      top: safePadding.top,
      bottom: safePadding.bottom,
    );
  }
}

class const _AppDrawerSurface({
  required final _AppWithResponsiveDrawerState state,
  required final bool isDesktop,
  required final bool isExpanded,
  required final double expansionProgress,
  required final EdgeInsetsDirectional padding,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    child: _AppDrawerSidebar(
      state: state,
      isDesktop: isDesktop,
      isExpanded: isExpanded,
      expansionProgress: expansionProgress,
      padding: padding,
    ),
  );
}

class const _AppDrawerSidebar({
  required final _AppWithResponsiveDrawerState state,
  required final bool isDesktop,
  required final bool isExpanded,
  required final double expansionProgress,
  required final EdgeInsetsDirectional padding,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = state.widget;

    return AuraSidebar(
      navigationItems: app.navigationItems,
      onNavigationTap: app.onNavigationTap,
      isExpanded: isExpanded,
      expansionProgress: expansionProgress,
      selectedIndex: app.selectedIndex,
      header: _AppDrawerHeader(
        state: state,
        isDesktop: isDesktop,
        isExpanded: isExpanded,
        expansionProgress: expansionProgress,
      ),
      middleSection: _conversationsSection(app.workspaceId),
      padding: padding,
    );
  }

  Widget? _conversationsSection(String workspaceId) {
    if (!isDesktop) {
      return _SidebarConversationsSection(workspaceId: workspaceId);
    }
    if (expansionProgress <= 0) return null;
    return _AnimatedConversationsSection(
      workspaceId: workspaceId,
      progress: expansionProgress,
      isExpanded: isExpanded,
    );
  }
}

class _AnimatedConversationsSection extends StatelessWidget {
  static const _minContentWidth = 200.0;

  _AnimatedConversationsSection({
    required String workspaceId,
    required double progress,
    required bool isExpanded,
  }) : _child = LayoutBuilder(
         builder: (context, constraints) {
           final width = constraints.maxWidth.clamp(
             _minContentWidth,
             double.infinity,
           );
           return _SidebarTransitionVisibility(
             progress: progress,
             isExpanded: isExpanded,
             ignoring: !isExpanded,
             child: _ConversationsClip(workspaceId: workspaceId, width: width),
           );
         },
       );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;
}

class const _ConversationsClip({
  required final String workspaceId,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRect(
    child: OverflowBox(
      fit: OverflowBoxFit.deferToChild,
      alignment: AlignmentDirectional.centerStart,
      minWidth: width,
      maxWidth: width,
      child: _SidebarConversationsSection(workspaceId: workspaceId),
    ),
  );
}

class const _SidebarTransitionVisibility({
  required final double progress,
  required final bool isExpanded,
  required final bool ignoring,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: progress,
    child: IgnorePointer(
      ignoring: ignoring,
      child: ExcludeFocus(
        excluding: !isExpanded,
        child: ExcludeSemantics(excluding: !isExpanded, child: child),
      ),
    ),
  );
}

class const _AppDrawerHeader({
  required final _AppWithResponsiveDrawerState state,
  required final bool isDesktop,
  required final bool isExpanded,
  required final double expansionProgress,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => _WorkspaceHeader(
    workspaceId: state.widget.workspaceId,
    isDesktop: isDesktop,
    isExpanded: isExpanded,
    expansionProgress: expansionProgress,
    toggleKey: state._sidebarToggleKey,
    onToggle: state._toggleDesktopSidebar,
  );
}

class const _WorkspaceHeader({
  required final String workspaceId,
  required final bool isDesktop,
  required final bool isExpanded,
  required final double expansionProgress,
  required final GlobalKey toggleKey,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _WorkspaceHeaderContent(
    workspaceId: workspaceId,
    isDesktop: isDesktop,
    isExpanded: isExpanded,
    expansionProgress: expansionProgress,
    toggleKey: toggleKey,
    onToggle: onToggle,
  );
}

class const _WorkspaceHeaderContent({
  required final String workspaceId,
  required final bool isDesktop,
  required final bool isExpanded,
  required final double expansionProgress,
  required final GlobalKey toggleKey,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => isDesktop
      ? _DesktopWorkspaceHeader(
          workspaceId: workspaceId,
          isExpanded: isExpanded,
          progress: expansionProgress,
          toggleKey: toggleKey,
          onToggle: onToggle,
        )
      : Column(
          mainAxisSize: .min,
          children: [
            if (isExpanded)
              _ExpandedWorkspaceHeader(
                workspaceId: workspaceId,
                isDesktop: isDesktop,
                onToggle: onToggle,
              ),
            if (isDesktop && !isExpanded)
              _CompactWorkspaceHeader(onToggle: onToggle),
          ],
        );
}

class _DesktopWorkspaceHeader extends StatelessWidget {
  static const _compactWidth = 80.0;
  static const _minimumWidth = 150.0;
  static const _maximumWidth = 400.0;
  static const _narrowWidth = 256.0;
  static const _toggleWidth = 64.0;
  static const _selectorGap = 56.0;

  _DesktopWorkspaceHeader({
    required String workspaceId,
    required bool isExpanded,
    required double progress,
    required GlobalKey toggleKey,
    required VoidCallback onToggle,
  }) : _child = LayoutBuilder(
         builder: (context, constraints) {
           final geometry = _geometry(
             constraints.maxWidth,
             progress,
             isExpanded,
           );
           return _DesktopWorkspaceHeaderFrame(
             workspaceId: workspaceId,
             availableWidth: constraints.maxWidth,
             selectorWidth: geometry.selectorWidth,
             progress: progress,
             isExpanded: isExpanded,
             narrow: geometry.narrow,
             embedded: geometry.embedded,
             toggle: _DesktopWorkspaceToggle(
               key: toggleKey,
               isExpanded: isExpanded,
               onToggle: onToggle,
             ),
           );
         },
       );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;

  static ({double selectorWidth, bool narrow, bool embedded}) _geometry(
    double availableWidth,
    double progress,
    bool isExpanded,
  ) {
    final width = _expandedWidth(availableWidth, progress);
    final narrow = width < _narrowWidth;
    final embedded = isExpanded && progress == 1 && !narrow;

    return (
      selectorWidth: narrow || embedded ? width : width - _selectorGap,
      narrow: narrow,
      embedded: embedded,
    );
  }

  static double _expandedWidth(double width, double progress) => progress > 0
      ? (_compactWidth + (width - _compactWidth) / progress).clamp(
          _minimumWidth,
          _maximumWidth,
        )
      : _minimumWidth;
}

class const _DesktopWorkspaceToggle({
  super.key,
  required final bool isExpanded,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _DesktopSidebarToggle(
    isExpanded: isExpanded,
    onToggle: onToggle,
    tooltip: _sidebarToggleTooltip(isExpanded, context),
  );
}

class _DesktopWorkspaceHeaderFrame extends StatelessWidget {
  _DesktopWorkspaceHeaderFrame({
    required String workspaceId,
    required double availableWidth,
    required double selectorWidth,
    required double progress,
    required bool isExpanded,
    required bool narrow,
    required bool embedded,
    required Widget toggle,
  }) : _child = Stack(
         children: [
           const SizedBox(
             height: _DesktopWorkspaceHeader._toggleWidth,
             width: double.infinity,
           ),
           if (progress > 0)
             _AnimatedWorkspaceSelector(
               workspaceId: workspaceId,
               width: selectorWidth,
               progress: progress,
               isExpanded: isExpanded,
               narrow: narrow,
               embedded: embedded,
               toggle: toggle,
             ),
           if (!embedded)
             PositionedDirectional(
               top: 0,
               start:
                   (availableWidth - _DesktopWorkspaceHeader._toggleWidth) *
                   (1 + progress) /
                   2,
               width: _DesktopWorkspaceHeader._toggleWidth,
               child: toggle,
             ),
         ],
       );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;
}

class _AnimatedWorkspaceSelector extends StatelessWidget {
  _AnimatedWorkspaceSelector({
    required String workspaceId,
    required double width,
    required double progress,
    required bool isExpanded,
    required bool narrow,
    required bool embedded,
    required Widget toggle,
  }) : _child = Padding(
         padding: EdgeInsetsDirectional.only(
           top: narrow ? _DesktopWorkspaceHeader._toggleWidth : 0,
           end: narrow || embedded ? 0 : _DesktopWorkspaceHeader._selectorGap,
         ),
         child: SizeTransition(
           sizeFactor: AlwaysStoppedAnimation(progress),
           axisAlignment: -1,
           child: ClipRect(
             child: OverflowBox(
               fit: OverflowBoxFit.deferToChild,
               alignment: AlignmentDirectional.centerStart,
               minWidth: width,
               maxWidth: width,
               child: _SidebarTransitionVisibility(
                 progress: progress,
                 isExpanded: isExpanded,
                 ignoring: progress < 1,
                 child: _WorkspaceSelectorHeader(
                   workspaceId: workspaceId,
                   trailingAction: embedded ? toggle : null,
                 ),
               ),
             ),
           ),
         ),
       );

  final Widget _child;

  @override
  Widget build(BuildContext context) => _child;
}

class const _ExpandedWorkspaceHeader({
  required final String workspaceId,
  required final bool isDesktop,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _WorkspaceSelectorHeader(
    workspaceId: workspaceId,
    trailingAction: isDesktop
        ? _DesktopSidebarToggle(
            isExpanded: true,
            onToggle: onToggle,
            tooltip: _sidebarToggleTooltip(true, context),
          )
        : null,
  );
}

class const _CompactWorkspaceHeader({required final VoidCallback onToggle})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _DesktopSidebarToggle(
    isExpanded: false,
    onToggle: onToggle,
    tooltip: _sidebarToggleTooltip(false, context),
  );
}

class const _DesktopSidebarToggle({
  super.key,
  required final bool isExpanded,
  required final VoidCallback onToggle,
  required final String tooltip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraPadding(
    child: Align(
      alignment: isExpanded ? .centerRight : .center,
      child: AuraIconButton(
        icon: isExpanded ? Icons.menu_open : Icons.menu,
        onPressed: onToggle,
        semanticLabel: tooltip,
        tooltip: tooltip,
      ),
    ),
    padding: .small,
  );
}

class const _WorkspaceSelectorHeader({
  required final String workspaceId,
  required final Widget? trailingAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraPadding(
    child: WorkspaceSelector(
      workspaceId: workspaceId,
      trailingAction: trailingAction,
    ),
    padding: .small,
  );
}

class const _SidebarConversationsSection({required final String workspaceId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      SidebarConversationsWidget(workspaceId: workspaceId);
}

String _sidebarToggleTooltip(bool isExpanded, BuildContext context) =>
    isExpanded
    ? LocaleKeys.navigation_drawer_collapse_sidebar_tooltip.tr(context: context)
    : LocaleKeys.navigation_drawer_expand_sidebar_tooltip.tr(context: context);
