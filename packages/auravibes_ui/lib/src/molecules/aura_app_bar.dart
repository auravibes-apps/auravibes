import 'package:auravibes_ui/src/tokens/aura_theme.dart';
import 'package:auravibes_ui/src/tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
// Retain Material; ponytail: Remove after UI decoupling.
// ignore: deprecated_member_use, migrate_design_widgets
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

const _titleFontSize = 17.0;

/// App bar following the Aura design system.
class AuraAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates an Aura app bar.
  const new({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.leadingWidth,
  });

  /// Title.
  final Widget? title;

  /// Actions.
  final List<Widget>? actions;

  /// Bottom of bar.
  final PreferredSizeWidget? bottom;

  /// Optional custom leading widget.
  final Widget? leading;

  /// Width reserved for the leading widget.
  final double? leadingWidth;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Widget?>('title', title));
  }

  @override
  Widget build(BuildContext context) => _AuraAppBarContent(
    appBar: this,
    brightness: Theme.of(context).brightness,
    titleStyle: .new(
      color: context.auraColors.foregroundOnSurface,
      fontSize: _titleFontSize,
      fontWeight: context.auraTheme.typography.fontWeightSemibold,
      fontFamily: context.auraTheme.typography.headingFontFamily,
    ),
  ).child;
}

class _AuraAppBarContent {
  new({
    required AuraAppBar appBar,
    required Brightness brightness,
    required TextStyle titleStyle,
  }) : child = AppBar(
         leading: appBar.leading,
         title: switch (appBar.title) {
           final title? => DefaultTextStyle.merge(
             style: titleStyle,
             softWrap: false,
             overflow: .ellipsis,
             maxLines: 1,
             child: title,
           ),
           _ => null,
         },
         actions: appBar.actions,
         bottom: appBar.bottom,
         elevation: 0,
         backgroundColor: DesignColors.transparent,
         centerTitle: true,
         leadingWidth: appBar.leadingWidth,
         systemOverlayStyle: brightness == Brightness.dark
             ? SystemUiOverlayStyle.light
             : SystemUiOverlayStyle.dark,
       );

  final Widget child;
}
