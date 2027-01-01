import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart';

/// Sizes the secondary rail for the theme density.
class const FeatureDestinationMasterPaneFrame({
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  static const _width = 220.0;
  static const _compactWidth = 180.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: context.auraTheme.interactionSizes.isCompact
        ? _compactWidth
        : _width,
    child: child,
  );
}
