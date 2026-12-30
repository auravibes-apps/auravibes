// Required: Existing test and UI helpers keep compact return flow.

import 'package:auravibes_app/domain/entities/tool_permission_mode.dart';
import 'package:auravibes_app/domain/entities/tools_group_entity.dart';
import 'package:auravibes_app/services/tools/models/resolved_tool_type.dart';
import 'package:auravibes_app/services/tools/native_tool_service.dart';
import 'package:auravibes_app/services/tools/tool_service.dart';
import 'package:auravibes_app/services/tools/user_tool_type.dart';
import 'package:auravibes_engine/auravibes_engine.dart';

class const BuildCombinedToolSpecsUseCase({
  required final Future<ToolsGroupEntity?> Function(String groupId)
  _getToolsGroupById,
  required final ToolSpec? Function({
    required String mcpServerId,
    required String toolName,
  })
  _getMcpToolSpec,
}) {
  Future<List<ToolCatalogCandidate<ResolvedTool>>> call(
    List<WorkspaceToolEntity> enabledTools,
  ) async {
    final candidates = <ToolCatalogCandidate<ResolvedTool>>[];
    final groups = <String, ToolsGroupEntity?>{};

    for (final workspaceTool in enabledTools) {
      final candidate = await _buildCandidate(workspaceTool, groups);
      if (candidate != null) candidates.add(candidate);
    }

    return candidates;
  }

  Future<ToolCatalogCandidate<ResolvedTool>?> _buildCandidate(
    WorkspaceToolEntity workspaceTool,
    Map<String, ToolsGroupEntity?> groups,
  ) async {
    final id = workspaceTool.workspaceToolsGroupId;
    if (!workspaceTool.belongsToGroup || id == null) {
      return _buildBuiltInCandidate(workspaceTool) ??
          _buildNativeCandidate(workspaceTool);
    }

    if (!groups.containsKey(id)) groups[id] = await _getToolsGroupById(id);

    return _buildMcpCandidate(workspaceTool, groups[id]);
  }

  ToolCatalogCandidate<ResolvedTool>? _buildBuiltInCandidate(
    WorkspaceToolEntity workspaceTool,
  ) {
    final toolType = workspaceTool.buildInType;
    if (toolType == null) return null;

    final userTool = ToolService.getTool(toolType);
    if (userTool == null) return null;

    return _builtInCandidate(workspaceTool, toolType, userTool);
  }

  ToolCatalogCandidate<ResolvedTool>? _buildNativeCandidate(
    WorkspaceToolEntity workspaceTool,
  ) {
    final nativeToolType = workspaceTool.nativeType;
    if (nativeToolType == null) return null;

    final nativeTool = NativeToolService.getTool(nativeToolType);
    if (nativeTool == null) return null;

    return ToolCatalogCandidate.reserved(
      spec: nativeTool.getTool(),
      target: ResolvedTool.native(
        tableId: workspaceTool.id,
        nativeToolType: nativeToolType,
      ),
    );
  }

  ToolCatalogCandidate<ResolvedTool>? _buildMcpCandidate(
    WorkspaceToolEntity workspaceTool,
    ToolsGroupEntity? toolGroup,
  ) {
    final mcpServerId = toolGroup?.mcpServerId;
    if (toolGroup == null || !toolGroup.isEnabled || mcpServerId == null) {
      return null;
    }

    final originalSpec = _getMcpToolSpec(
      mcpServerId: mcpServerId,
      toolName: workspaceTool.toolId,
    );
    if (originalSpec == null) return null;

    return _buildMcpToolCandidate(workspaceTool, mcpServerId, originalSpec);
  }

  ToolCatalogCandidate<ResolvedTool> _buildMcpToolCandidate(
    WorkspaceToolEntity workspaceTool,
    String mcpServerId,
    ToolSpec originalSpec,
  ) {
    // Ponytail: Legacy spec names carry slug; server ID is safe fallback.
    final mcpSlug = _mcpSlug(originalSpec, mcpServerId);

    return _mcpCandidate((
      workspaceTool: workspaceTool,
      mcpServerId: mcpServerId,
      originalSpec: originalSpec,
      mcpSlug: mcpSlug,
    ));
  }
}

ToolCatalogCandidate<ResolvedTool> _builtInCandidate(
  WorkspaceToolEntity workspaceTool,
  UserToolType toolType,
  UserToolEntity<Object, Object, Object> userTool,
) => ToolCatalogCandidate.external(
  spec: userTool.getTool(),
  target: ResolvedTool.builtIn(
    tableId: workspaceTool.id,
    toolIdentifier: workspaceTool.toolId,
    tooltype: toolType,
  ),
  sourceId: 'user:${workspaceTool.id}',
);

ResolvedTool _mcpTarget(
  WorkspaceToolEntity workspaceTool,
  String mcpServerId,
  String mcpSlug,
) => ResolvedTool.mcp(
  tableId: workspaceTool.id,
  toolIdentifier: workspaceTool.toolId,
  mcp: (
    mcpServerId: mcpServerId,
    mcpSlug: mcpSlug,
    outputSchemaJson: workspaceTool.outputSchemaJson,
  ),
);

ToolSpec _mcpSpec(WorkspaceToolEntity workspaceTool, ToolSpec originalSpec) =>
    .new(
      name: 'mcp_${workspaceTool.toolId}',
      description: originalSpec.description,
      inputJsonSchema: originalSpec.inputJsonSchema,
    );

String _mcpSlug(ToolSpec originalSpec, String mcpServerId) {
  final legacyTarget = const AgentToolNameResolver().resolve(originalSpec.name);

  return legacyTarget?.mcpSlug ?? mcpServerId;
}

ToolCatalogCandidate<ResolvedTool> _mcpCandidate(
  ({
    WorkspaceToolEntity workspaceTool,
    String mcpServerId,
    ToolSpec originalSpec,
    String mcpSlug,
  })
  request,
) {
  final workspaceTool = request.workspaceTool;

  return ToolCatalogCandidate.external(
    spec: _mcpSpec(workspaceTool, request.originalSpec),
    target: _mcpTarget(workspaceTool, request.mcpServerId, request.mcpSlug),
    sourceId:
        'mcp:${request.mcpServerId}:${workspaceTool.id}:'
        '${workspaceTool.toolId}',
  );
}
