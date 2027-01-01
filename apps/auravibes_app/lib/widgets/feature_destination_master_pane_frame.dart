import 'package:flutter/widgets.dart';

/// Sizes the secondary rail.
class const FeatureDestinationMasterPaneFrame({
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  static const _width = 180.0;

  @override
  Widget build(BuildContext context) => SizedBox(width: _width, child: child);
}
