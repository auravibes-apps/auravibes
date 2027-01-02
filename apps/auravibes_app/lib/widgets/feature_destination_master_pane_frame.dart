import 'package:auravibes_ui/ui.dart';
import 'package:flutter/widgets.dart';

/// Sizes the secondary rail.
class const FeatureDestinationMasterPaneFrame({
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  static const double _width = DesignLayout.masterPaneWidth;

  @override
  Widget build(BuildContext context) => SizedBox(width: _width, child: child);
}
