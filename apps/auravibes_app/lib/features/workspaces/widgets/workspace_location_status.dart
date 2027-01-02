import 'package:auravibes_app/features/workspaces/models/workspace_location_info.dart';
import 'package:auravibes_app/features/workspaces/widgets/workspace_location_access_action.dart';
import 'package:auravibes_app/features/workspaces/widgets/workspace_location_label.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:material_ui/material_ui.dart';

/// Displays the active workspace location and optional access details action.
class const WorkspaceLocationStatus({
  /// The location and sharing details to show.
  required final WorkspaceLocationInfo info,

  super.key,

  /// Opens details for a cloud workspace when available.
  final VoidCallback? onViewAccess,
}) extends StatelessWidget {
  IconData get _icon => switch (info.kind) {
    .onDevice => Icons.devices_outlined,
    .personalCloud => Icons.cloud_outlined,
    .teamWorkspace => Icons.groups_outlined,
    .cloud => Icons.cloud_queue_outlined,
  };

  @override
  Widget build(BuildContext context) => AuraPadding(
    // The access action moves to its own line when the rail is too narrow.
    child: Wrap(
      spacing: context.auraTheme.spacing.xs,
      crossAxisAlignment: .center,
      children: [
        _LocationName(icon: _icon, labelKey: info.labelKey()),
        if (onViewAccess case final callback?)
          WorkspaceLocationAccessAction(
            canViewMembers: info.canViewMembers,
            onPressed: callback,
          ),
      ],
    ),
    padding: const .horizontal(.md),
  );
}

class const _LocationName({
  required final IconData icon,
  required final String labelKey,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: .min,
    children: [
      AuraIcon(icon, size: .small),
      const AuraSizedBox(width: .xs),
      WorkspaceLocationLabel(labelKey: labelKey),
    ],
  );
}
