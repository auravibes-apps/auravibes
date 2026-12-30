// Required: Existing test and UI helpers keep compact return flow.
import 'package:auravibes_app/domain/entities/tool_permission_mode.dart';
import 'package:auravibes_app/domain/entities/tools_group_entity.dart';
import 'package:auravibes_app/domain/usecases/tools/mcp/build_combined_tool_specs_use_case.dart';
import 'package:auravibes_app/services/tools/models/resolved_tool_type.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    show
        AgentResolvedToolName,
        ToolSpec,
        buildToolCatalog,
        stableExternalToolNameSuffix;
import 'package:flutter_test/flutter_test.dart';

WorkspaceToolEntity _tool({
  required String id,
  required String toolId,
  String? groupId,
  String? outputSchemaJson,
}) => WorkspaceToolEntity(
  id: id,
  workspaceId: 'w1',
  toolId: toolId,
  isEnabled: true,
  permissionMode: .alwaysAsk,
  createdAt: .new(2025),
  updatedAt: .new(2025),
  outputSchemaJson: outputSchemaJson,
  workspaceToolsGroupId: groupId,
);

void main() {
  test('reads each group once per build and preserves tool order', () async {
    final reads = <String>[];
    final lookups = <String>[];
    var enabled = true;
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (id) async {
        reads.add(id);
        if (id == 'missing') return null;

        return ToolsGroupEntity(
          id: id,
          workspaceId: 'w1',
          name: id,
          isEnabled: enabled && id != 'disabled',
          permissions: .ask,
          createdAt: .new(2025),
          updatedAt: .new(2025),
          mcpServerId: 'server-$id',
        );
      },
      getMcpToolSpec: ({required mcpServerId, required toolName}) {
        lookups.add('$mcpServerId/$toolName');

        return ToolSpec(
          name: toolName,
          description: toolName,
          inputJsonSchema: const {},
        );
      },
    );
    final tools = [
      _tool(id: '1', toolId: 'first', groupId: 'a'),
      _tool(id: '2', toolId: 'hidden', groupId: 'disabled'),
      _tool(id: '3', toolId: 'gone', groupId: 'missing'),
      _tool(id: '4', toolId: 'calculator'),
      _tool(id: '5', toolId: 'second', groupId: 'b'),
      _tool(id: '6', toolId: 'hidden2', groupId: 'disabled'),
      _tool(id: '7', toolId: 'gone2', groupId: 'missing'),
      _tool(id: '8', toolId: 'third', groupId: 'a'),
    ];
    final result = await usecase.call(tools);
    expect(reads, ['a', 'disabled', 'missing', 'b']);
    expect(result.map((item) => item.target.tableId), ['1', '4', '5', '8']);
    expect(lookups, ['server-a/first', 'server-b/second', 'server-a/third']);

    enabled = false;
    reads.clear();
    lookups.clear();
    final refreshed = await usecase.call(tools);
    expect(reads, ['a', 'disabled', 'missing', 'b']);
    expect(refreshed.single.target.tableId, '4');
    expect(lookups, isEmpty);
  });

  test('propagates group read failure and retries on the next build', () async {
    var attempts = 0;
    final failure = StateError('Disconnected');
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async {
        attempts++;
        if (attempts == 1) throw failure;

        return null;
      },
      getMcpToolSpec: ({required mcpServerId, required toolName}) =>
          fail('Missing groups must not resolve tools'),
    );
    final tools = [_tool(id: '1', toolId: 'first', groupId: 'a')];

    await expectLater(usecase.call(tools), throwsA(same(failure)));
    expect(await usecase.call(tools), isEmpty);
    expect(attempts, 2);
  });

  test('includes mcp tool specs for grouped custom tools', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: 'mcp-1',
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) {
        expect(mcpServerId, 'mcp-1');
        expect(toolName, 'custom_tool');

        return ToolSpec(
          name: 'mcp_tool',
          description: 'desc',
          inputJsonSchema: {},
        );
      },
    );

    final result = await usecase.call([
      _tool(
        id: 't1',
        toolId: 'custom_tool',
        groupId: 'g1',
        outputSchemaJson: '{"type":"object"}',
      ),
    ]);

    expect(result, hasLength(1));
    expect(result.single.spec.name, 'mcp_custom_tool');
    expect(result.single.target.tableId, 't1');
    expect(result.single.target.mcpServerId, 'mcp-1');
    expect(result.single.target.outputSchemaJson, '{"type":"object"}');
  });

  test('includes built-in tool specs for calculator tool', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([_tool(id: 't1', toolId: 'calculator')]);

    expect(result, hasLength(1));
    expect(result.single.spec.name, 'calculator');
    expect(result.single.target.tableId, 't1');
  });

  test('skips built-in tool when tool type is unknown', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'nonexistent_builtin'),
    ]);

    expect(result, isEmpty);
  });

  test('includes native tool specs for url tool', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([_tool(id: 't2', toolId: 'url')]);

    expect(result, hasLength(1));
    expect(result.single.spec.name, 'url');
    expect(result.single.target.tableId, 't2');
  });

  test('keeps grouped tools as MCP beside local tools', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: 'mcp-1',
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) => ToolSpec(
        name: AgentResolvedToolName.mcp(
          tableId: 'mcp-row',
          toolIdentifier: toolName,
          mcpServerId: mcpServerId,
          mcpSlug: 'mcp-slug',
        ).fullName,
        description: toolName,
        inputJsonSchema: const {},
      ),
    );

    final result = await usecase.call([
      _tool(id: 'local-calculator', toolId: 'calculator'),
      _tool(id: 'mcp-calculator', toolId: 'calculator', groupId: 'g1'),
      _tool(id: 'local-url', toolId: 'url'),
      _tool(id: 'mcp-url', toolId: 'url', groupId: 'g1'),
    ]);

    expect(result, hasLength(4));
    expect(result.firstOrNull?.target.isBuiltIn, isTrue);
    expect(result[1].target.isMcp, isTrue);
    expect(result[2].target.isNative, isTrue);
    expect(result[3].target.isMcp, isTrue);
    expect(
      result
          .where((candidate) => candidate.target.isMcp)
          .map((candidate) => candidate.target.mcpServerId),
      ['mcp-1', 'mcp-1'],
    );

    final catalog = buildToolCatalog(result);
    final mcpCalculatorSuffix = stableExternalToolNameSuffix(
      'mcp:mcp-1:mcp-calculator:calculator',
      'mcp_calculator',
    );
    final localCalculatorSuffix = stableExternalToolNameSuffix(
      'user:local-calculator',
      'calculator',
    );
    final mcpUrlSuffix = stableExternalToolNameSuffix(
      'mcp:mcp-1:mcp-url:url',
      'mcp_url',
    );
    expect(catalog.specs.map((spec) => spec.name), [
      'calculator_$localCalculatorSuffix',
      'mcp_calculator_$mcpCalculatorSuffix',
      'url',
      'mcp_url_$mcpUrlSuffix',
    ]);
  });

  test('skips tool not belonging to a group', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([_tool(id: 't1', toolId: 'some_tool')]);

    expect(result, isEmpty);
  });

  test('skips tool when group returns null', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'some_tool', groupId: 'g1'),
    ]);

    expect(result, isEmpty);
  });

  test('skips tool when group has null mcpServerId', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'some_tool', groupId: 'g1'),
    ]);

    expect(result, isEmpty);
  });

  test('skips tool when its MCP group is disabled', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: false,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: 'mcp-1',
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) => ToolSpec(
        name: toolName,
        description: 'disabled tool',
        inputJsonSchema: const {},
      ),
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'some_tool', groupId: 'g1'),
    ]);

    expect(result, isEmpty);
  });

  test('skips tool when getMcpToolSpec returns null', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: 'mcp-1',
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'some_tool', groupId: 'g1'),
    ]);

    expect(result, isEmpty);
  });

  test('returns empty for empty enabled tools list', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (_) async => null,
      getMcpToolSpec: ({required mcpServerId, required toolName}) => null,
    );

    final result = await usecase.call([]);

    expect(result, isEmpty);
  });

  test('binds duplicate built-in and MCP specs to distinct targets', () async {
    final groups = {
      'github-group': 'github-server',
      'linear-group': 'linear-server',
    };
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: groupId,
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: groups[groupId],
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) => ToolSpec(
        name: AgentResolvedToolName.mcp(
          tableId: mcpServerId,
          toolIdentifier: toolName,
          mcpServerId: mcpServerId,
          mcpSlug: '$mcpServerId-slug',
        ).fullName,
        description: toolName,
        inputJsonSchema: const {},
      ),
    );

    final result = await usecase.call([
      _tool(id: 'calculator-row-1', toolId: 'calculator'),
      _tool(id: 'calculator-row-2', toolId: 'calculator'),
      _tool(id: 'github-search-row', toolId: 'search', groupId: 'github-group'),
      _tool(id: 'linear-search-row', toolId: 'search', groupId: 'linear-group'),
    ]);

    expect(result, hasLength(4));
    expect(result.map((value) => value.target.tableId).toSet(), hasLength(4));
    expect(
      result.where((value) => value.target.toolIdentifier == 'calculator'),
      hasLength(2),
    );
    expect(result.map((value) => value.spec.name), [
      'calculator',
      'calculator',
      'mcp_search',
      'mcp_search',
    ]);
    expect(
      result.map((value) => value.target),
      everyElement(isA<ResolvedTool>()),
    );
    expect(
      result
          .where((value) => value.target.isMcp)
          .map((value) => value.target.mcpServerId),
      ['github-server', 'linear-server'],
    );

    final catalog = buildToolCatalog(result);
    const githubSourceId = 'mcp:github-server:github-search-row:search';
    const linearSourceId = 'mcp:linear-server:linear-search-row:search';
    final githubSuffix = stableExternalToolNameSuffix(
      githubSourceId,
      'mcp_search',
    );
    final linearSuffix = stableExternalToolNameSuffix(
      linearSourceId,
      'mcp_search',
    );
    final calculatorOneSuffix = stableExternalToolNameSuffix(
      'user:calculator-row-1',
      'calculator',
    );
    final calculatorTwoSuffix = stableExternalToolNameSuffix(
      'user:calculator-row-2',
      'calculator',
    );
    expect(catalog.specs.map((value) => value.name), [
      'calculator_$calculatorOneSuffix',
      'calculator_$calculatorTwoSuffix',
      'mcp_search_$githubSuffix',
      'mcp_search_$linearSuffix',
    ]);
  });

  test('mixes built-in, native, and mcp tools', () async {
    final usecase = BuildCombinedToolSpecsUseCase(
      getToolsGroupById: (groupId) async => ToolsGroupEntity(
        id: groupId,
        workspaceId: 'w1',
        name: 'group',
        isEnabled: true,
        permissions: .ask,
        createdAt: .new(2025),
        updatedAt: .new(2025),
        mcpServerId: 'mcp-1',
      ),
      getMcpToolSpec: ({required mcpServerId, required toolName}) {
        return ToolSpec(
          name: 'mcp_tool',
          description: 'desc',
          inputJsonSchema: {},
        );
      },
    );

    final result = await usecase.call([
      _tool(id: 't1', toolId: 'calculator'),
      _tool(id: 't2', toolId: 'url'),
      _tool(id: 't3', toolId: 'remote_tool', groupId: 'g1'),
    ]);

    expect(result, hasLength(3));
    expect(result.firstOrNull?.spec.name, 'calculator');
    expect(result[1].spec.name, 'url');
    expect(result[2].spec.name, 'mcp_remote_tool');
  });
}
