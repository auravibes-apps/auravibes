import 'dart:async';

import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/providers/app_providers.dart';
import 'package:auravibes_app/router/draft_exit_registry_provider.dart';
import 'package:auravibes_app/widgets/responsive_shell_layout.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

export 'responsive_sliding_drawer_provider.dart';

enum _DrawerDragDirection { opening, closing }

typedef _MobileDragCallbacks = ({
  GestureDragStartCallback? onDragStart,
  GestureDragUpdateCallback? onDragUpdate,
  GestureDragEndCallback? onDragEnd,
});

class ResponsiveSlidingDrawerController {
  _ResponsiveSlidingDrawerState? _state;
  bool get isDesktop => _state?.isDesktop ?? false;
  void open() => _state?._openDrawer();
  void close() => _state?._closeDrawer();
  void toggle() => _state?._toggleDrawer();
  void closeIfMobile() {
    if (!isDesktop) {
      _state?._closeDrawer();
    }
  }
}

class const ResponsiveSlidingDrawer({
  /// The widget to be displayed in the drawer panel.
  required final Widget drawer,

  /// Builds the desktop drawer with its current expansion progress.
  final Widget Function(BuildContext, double)? desktopDrawerBuilder,

  /// The main content widget that will be displayed alongside the drawer.
  required final Widget body,

  /// A boolean flag indicating whether the application is currently in dark
  /// mode. This determines which scrim color and opacity settings are used.
  required final bool isDarkMode,

  /// An optional controller to programmatically open, close, or toggle the
  /// drawer state.
  required final ResponsiveSlidingDrawerController controller,

  /// Whether the drawer starts open.
  final bool initiallyOpen = false,

  /// Whether the desktop drawer is shown as a compact 80px navigation rail.
  ///
  /// The saved expanded width is kept separately and is not changed by this
  /// presentation mode.
  final bool isDesktopCompact = false,

  /// Whether the active app route has a page beneath it in its own navigator.
  final bool Function()? canPopCurrentRoute,
  super.key,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ResponsiveSlidingDrawer> createState() =>
      _ResponsiveSlidingDrawerState();
}

class _ResponsiveSlidingDrawerState
    extends ConsumerState<ResponsiveSlidingDrawer>
    with SingleTickerProviderStateMixin {
  static const _scrimGradientStartOpacityDarkMode = 0.2;
  static const _openRatio = 0.8;
  static const _desktopOpenRatio = 0.3;
  static const _desktopMinDrawerWidth = 150.0;
  static const _desktopMaxDrawerWidth = 400.0;
  static const _desktopCompactDrawerWidth = 80.0;
  // Default expanded width at desktop density; resizing still overrides it.
  static const _compactDensityDrawerWidth = 260.0;
  static const _desktopDrawerWidthPreferenceKey = 'app_desktop_drawer_width';
  static const _swipeVelocityThreshold = 500.0;
  static const _dragPercentageThreshold = 0.3;
  static const _dividerWidth = 5.0;
  static const _dividerVisibleWidth = 4.0;
  static const _dividerSettleTolerance = 0.5;
  static const _dividerIdleOpacity = 0.45;
  static const _mobileEdgeDragAreaWidth = 20.0;
  static const _gradientMiddleOpacity = 0.5;
  static const _gradientTrailingOpacity = 0.2;
  static const _drawerFullyOpenThreshold = 0.001;
  static const Color _scrimColorLightMode = DesignColors.neutral900;
  static const Color _scrimColorDarkMode = DesignColors.neutral50;
  static const _scrimColorOpacityLightMode = 0.36;
  static const _scrimColorOpacityDarkMode = 0.38;
  static const _scrimGradientStartOpacityLightMode = 0.14;
  static const _animationDuration = Duration(milliseconds: 250);
  static const _desktopExpansionDuration = Duration(milliseconds: 250);
  static const _scrimGradientWidth = 16.0;

  // Keep editor state when responsive layouts reparent the body.
  final GlobalKey _bodyKey = .new();
  AnimationController? _controller;
  double? _desktopDrawerWidth;
  double _resizeOvershoot = 0;
  bool _isHoveringDivider = false;
  bool _isResizing = false;
  bool _hasStartedDesktopDrawerWidthLoad = false;
  bool _hasResizedDesktopDrawer = false;
  bool _shouldPersistDesktopDrawerWidth = false;
  bool? _wasDesktop;

  bool _isOpen = false;

  bool? _dragStartedWhenOpen;
  _DrawerDragDirection? _dragDirection;
  double _backSwipeDistance = 0;

  bool get isDesktop =>
      ResponsiveShellLayout.isDesktop(MediaQuery.sizeOf(context).width);

  bool get isDrawerOnLeft => Directionality.of(context) == TextDirection.ltr;

  AnimationController get _requiredController {
    final controller = _controller;
    if (controller == null) {
      throw StateError('_controller is not initialized');
    }

    return controller;
  }

  @override
  void initState() {
    super.initState();
    _isOpen = widget.initiallyOpen;
    _controller = .new(duration: _animationDuration, vsync: this);
    if (_isOpen) _controller?.value = 1;
    _controller?.addListener(_handleControllerTick);
    widget.controller._state = this;
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _controller?.removeListener(_handleControllerTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ResponsiveSlidingDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._state = null;
      widget.controller._state = this;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final desktop = isDesktop;
    _updateDrawerPosture(desktop);
    if (desktop) _initializeDesktopDrawerWidth();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: ref.watch(draftExitRegistryProvider).changes,
    builder: (context, _) => isDesktop
        ? _DesktopDrawerLayout(state: this)
        : _MobileDrawerLayout(state: this),
  );

  double _bodyOffset(double drawerWidth) {
    final padding = MediaQuery.paddingOf(context);
    final leadingPadding = isDrawerOnLeft ? padding.left : padding.right;

    return (drawerWidth - leadingPadding) * _requiredController.value;
  }

  void _rebuild(VoidCallback callback) => setState(callback);
}

extension _ResponsiveSlidingDrawerDependencies
    on _ResponsiveSlidingDrawerState {
  void _updateDrawerPosture(bool desktop) {
    final previousDesktop = _wasDesktop;
    _wasDesktop = desktop;
    if (previousDesktop == null || previousDesktop == desktop) return;
    if (desktop) {
      _openDrawer();
    } else {
      _closeDrawer();
    }
  }

  void _initializeDesktopDrawerWidth() {
    final screenWidth = MediaQuery.sizeOf(context).width;
    _desktopDrawerWidth ??= context.auraTheme.interactionSizes.isCompact
        ? _ResponsiveSlidingDrawerState._compactDensityDrawerWidth
        : _ResponsiveSlidingDrawerState._desktopOpenRatio * screenWidth;
    _desktopDrawerWidth = _requiredDesktopDrawerWidth.clamp(
      _ResponsiveSlidingDrawerState._desktopMinDrawerWidth,
      _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
    );
    if (_hasStartedDesktopDrawerWidthLoad) return;
    _hasStartedDesktopDrawerWidthLoad = true;
    unawaited(_restoreDesktopDrawerWidth());
  }
}

extension _ResponsiveSlidingDrawerPreferences on _ResponsiveSlidingDrawerState {
  Future<void> _restoreDesktopDrawerWidth() async {
    final savedWidth = await _readSavedDesktopDrawerWidth();
    if (!mounted || _hasResizedDesktopDrawer || savedWidth == null) return;

    final restoredWidth = savedWidth.clamp(
      _ResponsiveSlidingDrawerState._desktopMinDrawerWidth,
      _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
    );
    if (restoredWidth == _desktopDrawerWidth) return;
    _rebuild(() => _desktopDrawerWidth = restoredWidth);
  }

  Future<double?> _readSavedDesktopDrawerWidth() async {
    try {
      final preferences = await ref.read(sharedPreferencesProvider.future);
      final savedWidth = preferences.getDouble(
        _ResponsiveSlidingDrawerState._desktopDrawerWidthPreferenceKey,
      );

      return savedWidth?.isFinite == true ? savedWidth : null;
    } on Object {
      // Keep the responsive default when local preferences are unavailable.
      return null;
    }
  }

  Future<void> _persistDesktopDrawerWidth(double width) async {
    try {
      final preferences = await ref.read(sharedPreferencesProvider.future);
      final _ = await preferences.setDouble(
        _ResponsiveSlidingDrawerState._desktopDrawerWidthPreferenceKey,
        width,
      );
    } on Object {
      // Drawer resizing remains usable if local preferences cannot be written.
      return;
    }
  }

  void _finishDesktopResize() {
    _setResizing(false);
    if (!_shouldPersistDesktopDrawerWidth) return;

    _shouldPersistDesktopDrawerWidth = false;
    final width = _desktopDrawerWidth;
    if (width != null) unawaited(_persistDesktopDrawerWidth(width));
  }
}

extension _ResponsiveSlidingDrawerAppearance on _ResponsiveSlidingDrawerState {
  double get _requiredDesktopDrawerWidth {
    final width = _desktopDrawerWidth;
    if (width == null) {
      throw StateError('Desktop drawer width is not initialized');
    }

    return width;
  }

  double get _gradientStartOpacity => widget.isDarkMode
      ? _ResponsiveSlidingDrawerState._scrimGradientStartOpacityDarkMode
      : _ResponsiveSlidingDrawerState._scrimGradientStartOpacityLightMode;

  double get _scrimOpacity => widget.isDarkMode
      ? _ResponsiveSlidingDrawerState._scrimColorOpacityDarkMode
      : _ResponsiveSlidingDrawerState._scrimColorOpacityLightMode;

  Color get _scrimColor => widget.isDarkMode
      ? _ResponsiveSlidingDrawerState._scrimColorDarkMode
      : _ResponsiveSlidingDrawerState._scrimColorLightMode;

  double get _currentDrawerWidth {
    final screenWidth = MediaQuery.sizeOf(context).width;

    if (isDesktop) {
      if (widget.isDesktopCompact) {
        return _ResponsiveSlidingDrawerState._desktopCompactDrawerWidth;
      }

      return _desktopDrawerWidth ??
          (_ResponsiveSlidingDrawerState._desktopOpenRatio * screenWidth);
    }

    return (_ResponsiveSlidingDrawerState._openRatio * screenWidth).clamp(
      0.0,
      _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
    );
  }

  bool get _drawerFullyOpen =>
      _requiredController.value >=
      1.0 - _ResponsiveSlidingDrawerState._drawerFullyOpenThreshold;

  bool get _isDividerHighlighted =>
      _isHoveringDivider || _isResizing || _resizeOvershoot != 0.0;

  double _desktopExpansionProgress(double width) {
    const compactWidth =
        _ResponsiveSlidingDrawerState._desktopCompactDrawerWidth;
    return ((width - compactWidth) /
            (_requiredDesktopDrawerWidth - compactWidth))
        .clamp(0.0, 1.0);
  }
}

extension _ResponsiveSlidingDrawerAnimation on _ResponsiveSlidingDrawerState {
  void _closeDrawer() {
    const settledThreshold = 0.001;
    if (settledThreshold >= _requiredController.value) {
      _isOpen = false;

      return;
    }
    _requiredController
        .animateTo(
          0,
          duration: _ResponsiveSlidingDrawerState._animationDuration,
        )
        .then((_) {
          _isOpen = false;
        });
  }

  void _openDrawer() {
    const settledThreshold = 0.001;
    if (_requiredController.value >= 1.0 - settledThreshold) {
      _isOpen = true;

      return;
    }
    _requiredController
        .animateTo(
          1,
          duration: _ResponsiveSlidingDrawerState._animationDuration,
        )
        .then((_) {
          _isOpen = true;
        });
  }

  void _toggleDrawer() {
    if (_isOpen) {
      _closeDrawer();
    } else {
      _openDrawer();
    }
  }

  void _handleControllerTick() => _rebuild(() {
    final _ = Object();
  });
}

extension _ResponsiveSlidingDrawerResize on _ResponsiveSlidingDrawerState {
  void _handleDividerPanUpdate(DragUpdateDetails details) {
    if (_requiredController.value < 0.99) return;
    final delta = details.delta.dx * (isDrawerOnLeft ? 1 : -1);
    final previousWidth = _requiredDesktopDrawerWidth;

    _applyDesktopResizeDelta(delta);
    _clampDesktopDrawerWidth();
    if (_requiredDesktopDrawerWidth != previousWidth) {
      _hasResizedDesktopDrawer = true;
      _shouldPersistDesktopDrawerWidth = true;
    }
    _rebuild(() {
      final _ = Object();
    });
  }

  void _applyDesktopResizeDelta(double delta) {
    if (_isResizeBeyondMax(delta) || _isResizeBeyondMin(delta)) {
      _resizeOvershoot += delta;

      return;
    }

    if (_resizeOvershoot == 0.0) {
      _desktopDrawerWidth = (_requiredDesktopDrawerWidth + delta).clamp(
        _ResponsiveSlidingDrawerState._desktopMinDrawerWidth,
        _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
      );

      return;
    }

    _applyOvershootRecovery(delta);
  }

  bool _isResizeBeyondMax(double delta) =>
      _requiredDesktopDrawerWidth >=
          _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth &&
      delta > 0;

  bool _isResizeBeyondMin(double delta) =>
      _requiredDesktopDrawerWidth <=
          _ResponsiveSlidingDrawerState._desktopMinDrawerWidth &&
      delta < 0;

  void _applyOvershootRecovery(double delta) {
    if (!_isReversingOvershoot(delta)) {
      _resizeOvershoot += delta;

      return;
    }

    if (_isDeltaWithinOvershoot(delta)) {
      _resizeOvershoot += delta;

      return;
    }

    _applyRemainingResize(delta);
  }

  bool _isReversingOvershoot(double delta) =>
      (_resizeOvershoot > 0 && delta < 0) ||
      (_resizeOvershoot < 0 && delta > 0);

  bool _isDeltaWithinOvershoot(double delta) =>
      delta.abs() < _resizeOvershoot.abs();
}

extension _ResponsiveSlidingDrawerResizeBounds
    on _ResponsiveSlidingDrawerState {
  void _applyRemainingResize(double delta) {
    final remaining = delta.abs() - _resizeOvershoot.abs();
    _resizeOvershoot = 0.0;
    final direction = delta > 0 ? remaining : -remaining;
    _desktopDrawerWidth = (_requiredDesktopDrawerWidth + direction).clamp(
      _ResponsiveSlidingDrawerState._desktopMinDrawerWidth,
      _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
    );
  }

  void _clampDesktopDrawerWidth() {
    _desktopDrawerWidth = _requiredDesktopDrawerWidth.clamp(
      _ResponsiveSlidingDrawerState._desktopMinDrawerWidth,
      _ResponsiveSlidingDrawerState._desktopMaxDrawerWidth,
    );
  }

  void _setResizing(bool value) {
    _rebuild(() {
      _isResizing = value;
      _resizeOvershoot = 0.0;
    });
  }

  void _setDividerHover(bool value) =>
      _rebuild(() => _isHoveringDivider = value);
}

extension _ResponsiveSlidingDrawerDrag on _ResponsiveSlidingDrawerState {
  void _handleDragEnd(DragEndDetails details) {
    if (_isResizing || _dragDirection == null) return;
    final velocity =
        details.velocity.pixelsPerSecond.dx * (isDrawerOnLeft ? 1 : -1);
    _settleDrag(velocity);
    _resetDrag();
  }

  void _settleDrag(double velocity) {
    if (velocity.abs() >=
        _ResponsiveSlidingDrawerState._swipeVelocityThreshold) {
      _settleByVelocity(velocity);

      return;
    }

    _settleByProgress();
  }

  void _settleByVelocity(double velocity) {
    if (velocity > 0) {
      _openDrawer();
    } else {
      _closeDrawer();
    }
  }

  void _settleByProgress() {
    if (_requiredController.value >=
        _ResponsiveSlidingDrawerState._dragPercentageThreshold) {
      _openDrawer();
    } else {
      _closeDrawer();
    }
  }

  void _resetDrag() {
    _dragStartedWhenOpen = null;
    _dragDirection = null;
  }
}

extension _ResponsiveSlidingDrawerDeviceGesture
    on _ResponsiveSlidingDrawerState {
  bool _isMobilePlatform(BuildContext context) {
    final platform = Theme.of(context).platform;

    return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
  }

  _MobileDragCallbacks _mobileDragCallbacks(BuildContext context) {
    if (!_isMobilePlatform(context)) {
      return (onDragStart: null, onDragUpdate: null, onDragEnd: null);
    }

    return (
      onDragStart: _handleDragStart,
      onDragUpdate: _handleDragUpdate,
      onDragEnd: _handleDragEnd,
    );
  }

  void _closeIfFullyOpen(bool drawerFullyOpen) {
    if (drawerFullyOpen) _closeDrawer();
  }

  void _closeIfFullyOpenCurrent() => _closeIfFullyOpen(_drawerFullyOpen);

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_isResizing) return;
    final primaryDelta = details.primaryDelta;
    if (primaryDelta == null) return;

    final delta = primaryDelta * (isDrawerOnLeft ? 1 : -1);
    if (!_updateDragDirection(delta)) return;
    final effectiveWidth = _currentDrawerWidth;
    _requiredController.value += delta / effectiveWidth;
  }

  bool _updateDragDirection(double primaryDelta) {
    if (_dragDirection != null) return true;

    final direction = _dragDirectionFor(primaryDelta);
    if (direction == null) return false;
    _dragDirection = direction;

    return true;
  }

  _DrawerDragDirection? _dragDirectionFor(double primaryDelta) {
    if (_dragStartedWhenOpen == false && primaryDelta > 0) {
      return .opening;
    }

    if ((_dragStartedWhenOpen ?? false) && primaryDelta < 0) {
      return .closing;
    }

    return null;
  }

  void _handleDragStart(DragStartDetails _) {
    _dragStartedWhenOpen = _isOpen;
    _dragDirection = null;
  }
}

extension _ResponsiveSlidingDrawerBackGesture on _ResponsiveSlidingDrawerState {
  _MobileDragCallbacks _guardedBackDragCallbacks() => (
    onDragStart: _startBackSwipe,
    onDragUpdate: _updateBackSwipe,
    onDragEnd: _finishBackSwipe,
  );

  bool _isGuardedBackSwipe(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return false;
    final router = GoRouter.maybeOf(context);
    if (router == null || !_canPopCurrentRoute(router)) return false;
    final registry = ref.read(draftExitRegistryProvider);

    return registry.hasActiveRoute(router) &&
        !registry.canUseNativeBack(router);
  }

  bool _usesNativeBackSwipe(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return false;
    final router = GoRouter.maybeOf(context);
    if (router == null || !_canPopCurrentRoute(router)) return false;
    final registry = ref.read(draftExitRegistryProvider);

    return !registry.hasActiveRoute(router) ||
        registry.canUseNativeBack(router);
  }

  bool _canPopCurrentRoute(GoRouter router) =>
      widget.canPopCurrentRoute?.call() ?? router.canPop();

  void _startBackSwipe(DragStartDetails _) => _backSwipeDistance = 0;

  void _updateBackSwipe(DragUpdateDetails details) {
    _backSwipeDistance +=
        (details.primaryDelta ?? 0) * (isDrawerOnLeft ? 1 : -1);
  }

  void _finishBackSwipe(DragEndDetails details) {
    final backDistance = _backSwipeDistance;
    _backSwipeDistance = 0;
    final backVelocity =
        details.velocity.pixelsPerSecond.dx * (isDrawerOnLeft ? 1 : -1);
    if (backVelocity < 0 ||
        (backDistance <
                _ResponsiveSlidingDrawerState._mobileEdgeDragAreaWidth &&
            backVelocity <
                _ResponsiveSlidingDrawerState._swipeVelocityThreshold)) {
      return;
    }
    unawaited(_confirmAndPopRoute());
  }

  Future<void> _confirmAndPopRoute() async {
    final router = GoRouter.maybeOf(context);
    if (router == null || !_canPopCurrentRoute(router)) return;
    final registry = ref.read(draftExitRegistryProvider);
    if (!await registry.canExitActive(router) ||
        !mounted ||
        !_canPopCurrentRoute(router)) {
      return;
    }
    router.pop();
  }
}

class const _DesktopDrawerLayout({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: state._currentDrawerWidth),
    curve: Curves.easeInOutSine,
    duration: _duration(context),
    builder: (context, width, _) =>
        _DesktopDrawerFrame(state: state, width: width),
  );

  Duration _duration(BuildContext context) =>
      state._isResizing || MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : _ResponsiveSlidingDrawerState._desktopExpansionDuration;
}

class const _DesktopDrawerFrame({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _DesktopDrawerBody(state: state, width: width),
      _DesktopDrawerPanel(state: state, width: width),
      if (state._drawerFullyOpen &&
          width > _ResponsiveSlidingDrawerState._desktopCompactDrawerWidth)
        _DesktopDrawerDivider(state: state, width: width),
    ],
  );
}

class const _DesktopDrawerBody({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state._requiredController,
    builder: (context, _) => _DesktopBodyPosition(state: state, width: width),
  );
}

class const _DesktopBodyPosition({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: state._bodyOffset(width),
      top: 0,
      end: 0,
      bottom: 0,
      child: KeyedSubtree(key: state._bodyKey, child: state.widget.body),
    );
  }
}

class const _DesktopDrawerPanel({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state._requiredController,
    builder: (context, _) => _DesktopPanelPosition(state: state, width: width),
  );
}

class const _DesktopPanelPosition({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PositionedDirectional(
    start: 0,
    top: 0,
    bottom: 0,
    width: width,
    child: _DesktopPanelTranslation(state: state, width: width),
  );
}

class const _DesktopPanelTranslation({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  double get _offset =>
      (state.isDrawerOnLeft ? -1 : 1) *
      width *
      (1 - state._requiredController.value);

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: .new(_offset, 0),
    child: ClipRect(
      child: _DrawerFocusBox(state: state, width: width),
    ),
  );
}

class const _DrawerFocusBox({
  required final _ResponsiveSlidingDrawerState state,
  final double? width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width ?? state._currentDrawerWidth,
    height: MediaQuery.sizeOf(context).height,
    child: ColoredBox(
      color: context.auraColors.surface,
      child: _DrawerFocusScope(state: state, width: width),
    ),
  );
}

class const _DrawerFocusScope({
  required final _ResponsiveSlidingDrawerState state,
  final double? width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FocusScope(
    canRequestFocus: state._drawerFullyOpen,
    descendantsAreFocusable: state._drawerFullyOpen,
    descendantsAreTraversable: state._drawerFullyOpen,
    child: _DrawerContents(state: state, width: width),
  );
}

class const _DrawerContents({
  required final _ResponsiveSlidingDrawerState state,
  final double? width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final builder = state.widget.desktopDrawerBuilder;
    final value = width;
    if (value == null || builder == null) return state.widget.drawer;

    return builder(context, state._desktopExpansionProgress(value));
  }
}

class const _DesktopDrawerDivider({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PositionedDirectional(
    start: width - _ResponsiveSlidingDrawerState._dividerWidth / 2,
    top: 0,
    bottom: 0,
    width: _ResponsiveSlidingDrawerState._dividerWidth,
    child: _DesktopDividerVisibility(state: state, width: width),
  );
}

class const _DesktopDividerVisibility({
  required final _ResponsiveSlidingDrawerState state,
  required final double width,
}) extends StatelessWidget {
  bool get _ignoring =>
      state.widget.isDesktopCompact ||
      width <
          state._requiredDesktopDrawerWidth -
              _ResponsiveSlidingDrawerState._dividerSettleTolerance;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: _ignoring,
    child: Opacity(
      opacity: state._desktopExpansionProgress(width),
      child: _DesktopDividerInteraction(state: state),
    ),
  );
}

class const _DesktopDividerInteraction({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => state._setDividerHover(true),
    onExit: (_) => state._setDividerHover(false),
    cursor: SystemMouseCursors.resizeColumn,
    child: _DesktopDividerTooltip(state: state),
  );
}

class const _DesktopDividerTooltip({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tooltip = LocaleKeys.navigation_drawer_resize_handle_tooltip.tr(
      context: context,
    );

    return AuraTooltip(
      message: tooltip,
      child: _DesktopDividerSemantics(state: state, tooltip: tooltip),
    );
  }
}

class const _DesktopDividerSemantics({
  required final _ResponsiveSlidingDrawerState state,
  required final String tooltip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hint = LocaleKeys.navigation_drawer_resize_handle_hint.tr(
      context: context,
    );

    return Semantics(
      child: _DesktopDividerVisual(state: state),
      label: tooltip,
      hint: hint,
    );
  }
}

class const _DesktopDividerVisual({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _DesktopDividerOpacity(state: state);
}

class const _DesktopDividerOpacity({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    child: _DesktopDividerGesture(state: state),
    opacity: state._isDividerHighlighted
        ? 1.0
        : _ResponsiveSlidingDrawerState._dividerIdleOpacity,
    duration: const Duration(milliseconds: 200),
  );
}

class const _DesktopDividerGesture({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: _DesktopDividerIndicator(color: _color(context)),
      onPanStart: (_) => state._setResizing(true),
      onPanUpdate: state._handleDividerPanUpdate,
      onPanEnd: (_) => state._finishDesktopResize(),
      onPanCancel: state._finishDesktopResize,
      behavior: .opaque,
    );
  }

  Color _color(BuildContext context) =>
      state._isHoveringDivider || state._isResizing
      ? context.auraColors.primary
      : context.auraColors.outlineVariant;
}

class const _DesktopDividerIndicator({required final Color color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: _ResponsiveSlidingDrawerState._dividerWidth,
    child: Center(
      child: Container(
        color: color,
        width: _ResponsiveSlidingDrawerState._dividerVisibleWidth,
        height: .infinity,
      ),
    ),
  );
}

class const _MobileDrawerLayout({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _MobileDrawerBody(state: state),
      _MobileDrawerScrim(state: state),
      _MobileDrawerPanel(state: state),
      if (state._isMobilePlatform(context))
        _MobileDrawerEdgeDragArea(state: state),
    ],
  );
}

class const _MobileDrawerBody({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state._requiredController,
    builder: (context, _) => _MobileBodyPosition(state: state),
  );
}

class const _MobileBodyPosition({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: .new(
        (state.isDrawerOnLeft ? 1 : -1) *
            state._bodyOffset(state._currentDrawerWidth),
        0,
      ),
      child: _MobileBodyGesture(state: state),
    );
  }
}

class const _MobileBodyGesture({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: KeyedSubtree(key: state._bodyKey, child: state.widget.body),
      onTap: state._closeIfFullyOpenCurrent,
      behavior: .opaque,
    );
  }
}

class const _MobileDrawerEdgeDragArea({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PositionedDirectional(
    start: 0,
    top: MediaQuery.paddingOf(context).top + kToolbarHeight,
    bottom: 0,
    width: _ResponsiveSlidingDrawerState._mobileEdgeDragAreaWidth,
    child: IgnorePointer(
      ignoring:
          state._requiredController.value != 0 ||
          state._usesNativeBackSwipe(context),
      child: _MobileDrawerEdgeDragGesture(state: state),
    ),
  );
}

class const _MobileDrawerEdgeDragGesture({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isGuardedBackSwipe = state._isGuardedBackSwipe(context);
    final callbacks = isGuardedBackSwipe
        ? state._guardedBackDragCallbacks()
        : state._mobileDragCallbacks(context);

    return GestureDetector(
      child: const SizedBox.expand(),
      onHorizontalDragStart: callbacks.onDragStart,
      onHorizontalDragUpdate: callbacks.onDragUpdate,
      onHorizontalDragEnd: callbacks.onDragEnd,
      behavior: .opaque,
    );
  }
}

class const _MobileDrawerScrim({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state._requiredController,
    builder: (context, _) => _MobileScrimPosition(state: state),
  );
}

class const _MobileScrimPosition({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: .new(
        (state.isDrawerOnLeft ? 1 : -1) *
            state._bodyOffset(state._currentDrawerWidth),
        0,
      ),
      child: _MobileScrimGesture(state: state),
    );
  }
}

class const _MobileScrimGesture({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: state._requiredController.value == 0,
    child: _MobileScrimInteraction(state: state),
  );
}

class const _MobileScrimInteraction({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final callbacks = state._mobileDragCallbacks(context);

    return GestureDetector(
      child: _MobileScrimSurface(state: state),
      onTap: state._closeIfFullyOpenCurrent,
      onHorizontalDragStart: callbacks.onDragStart,
      onHorizontalDragUpdate: callbacks.onDragUpdate,
      onHorizontalDragEnd: callbacks.onDragEnd,
    );
  }
}

class _MobileScrimSurface extends Stack {
  new({required this.state})
    : super(
        children: [
          _MobileScrimColor(state: state),
          _MobileScrimGradient(state: state),
        ],
      );

  final _ResponsiveSlidingDrawerState state;
}

class const _MobileScrimColor({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final value = state._requiredController.value;

    return Container(
      color: state._scrimColor.withValues(alpha: state._scrimOpacity * value),
    );
  }
}

class const _MobileScrimGradient({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PositionedDirectional(
    start: 0,
    top: 0,
    bottom: 0,
    width: _ResponsiveSlidingDrawerState._scrimGradientWidth,
    child: _MobileScrimGradientLayer(state: state),
  );
}

class const _MobileScrimGradientLayer({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final value = state._requiredController.value;
    final color = state.widget.isDarkMode ? Colors.black : state._scrimColor;
    final opacity = state._gradientStartOpacity * value;

    return IgnorePointer(
      child: _MobileScrimGradientFill(color: color, opacity: opacity),
    );
  }
}

class const _MobileScrimGradientFill({
  required final Color color,
  required final double opacity,
}) extends StatelessWidget {
  LinearGradient get _gradient => LinearGradient(
    colors: _gradientColors,
    stops: const [0.0, 0.2, 0.6, 1.0],
  );

  List<Color> get _gradientColors => [
    _withOpacity(opacity),
    _withOpacity(
      opacity * _ResponsiveSlidingDrawerState._gradientMiddleOpacity,
    ),
    _withOpacity(
      opacity * _ResponsiveSlidingDrawerState._gradientTrailingOpacity,
    ),
    _withOpacity(0),
  ];

  @override
  Widget build(BuildContext context) =>
      Container(decoration: BoxDecoration(gradient: _gradient));

  Color _withOpacity(double alpha) => color.withValues(alpha: alpha);
}

class const _MobileDrawerPanel({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state._requiredController,
    builder: (context, _) => _MobilePanelPosition(state: state),
  );
}

class const _MobilePanelPosition({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final animation = state._requiredController;
    final drawerWidth = state._currentDrawerWidth;

    return PositionedDirectional(
      start: 0,
      top: 0,
      bottom: 0,
      width: drawerWidth,
      child: Transform.translate(
        offset: .new(
          (state.isDrawerOnLeft ? -1 : 1) * drawerWidth * (1 - animation.value),
          0,
        ),
        child: _MobilePanelGesture(state: state),
      ),
    );
  }
}

class const _MobilePanelGesture({
  required final _ResponsiveSlidingDrawerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final callbacks = state._mobileDragCallbacks(context);

    return GestureDetector(
      child: _DrawerFocusBox(state: state),
      onHorizontalDragStart: callbacks.onDragStart,
      onHorizontalDragUpdate: callbacks.onDragUpdate,
      onHorizontalDragEnd: callbacks.onDragEnd,
      behavior: .opaque,
    );
  }
}
