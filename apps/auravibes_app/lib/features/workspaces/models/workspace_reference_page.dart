import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';

class const WorkspaceReferencePage({
  required final List<WorkspaceRecord> records,
  final String? nextId,
});

typedef WorkspaceReferenceSource = ({String tableId, String columnId});

/// Successful reference labels may be shared within one rendered page.
/// Repositories with per-read grants must not opt in.
abstract interface class PageStableWorkspaceReferences
    implements WorkspaceReferenceRepository {}

abstract interface class WorkspaceReferenceRepository {
  Future<WorkspaceRecord> record(String tableId, String id);
  Future<WorkspaceReferencePage> tableTargets(
    String tableId, {
    required String search,
    String? afterId,
  });
  Future<WorkspaceReferencePage> targets(
    WorkspaceReferenceSource source, {
    required String search,
    String? afterId,
    String? parentId,
  });
  Future<WorkspaceReferencePage> reverse({
    required String tableId,
    required String recordId,
    String? afterId,
  });
}
