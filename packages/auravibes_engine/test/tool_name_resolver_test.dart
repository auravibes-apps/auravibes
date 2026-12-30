import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:test/test.dart';

void main() {
  group('AgentToolNameResolver', () {
    const resolver = AgentToolNameResolver(
      skillControlToolNames: {activateSkillToolName},
    );

    test('resolves skill control names from configured set', () {
      final tool = resolver.resolve(activateSkillToolName);

      expect(tool?.kind, AgentResolvedToolKind.skillControl);
      expect(tool?.toolIdentifier, activateSkillToolName);
    });

    test('resolves connector command names independently of skills', () {
      const connectorOnlyResolver = AgentToolNameResolver(
        skillControlToolNames: {},
      );
      final tool = connectorOnlyResolver.resolve(executeConnectorToolName);

      expect(tool?.kind, AgentResolvedToolKind.connectorCommand);
      expect(tool?.toolIdentifier, executeConnectorToolName);
      expect(tool?.fullName, executeConnectorToolName);
    });

    test('resolves app native skill tools', () {
      final tool = resolver.resolve('skill__app_native__agents__run_sub_agent');

      expect(tool?.kind, AgentResolvedToolKind.skillNative);
      expect(tool?.skillSlug, 'agents');
      expect(tool?.toolIdentifier, 'run_sub_agent');
      expect(tool?.fullName, 'skill__app_native__agents__run_sub_agent');
    });

    test('plain workspace names only resolve when configured', () {
      const configured = AgentToolNameResolver(
        skillControlToolNames: {'lookup_user'},
      );
      expect(resolver.resolve('lookup_user'), isNull);
      expect(
        configured.resolve('lookup_user')?.kind,
        AgentResolvedToolKind.skillControl,
      );
      expect(resolver.resolve('prefix_mcp_server_calc_sum'), isNull);
    });

    test('resolves MCP tool names', () {
      final tool = resolver.resolve('mcp_server-1_calc_sum');

      expect(tool?.kind, AgentResolvedToolKind.mcp);
      expect(tool?.tableId, 'server-1');
      expect(tool?.mcpServerId, 'server-1');
      expect(tool?.mcpSlug, 'calc');
      expect(tool?.toolIdentifier, 'sum');
      expect(tool?.fullName, 'mcp_server-1_calc_sum');
    });

    test('resolves built-in and native tool names', () {
      final builtIn = resolver.resolve('built_in_calc_calculator');
      final native = resolver.resolve('native_url_url');

      expect(builtIn?.kind, AgentResolvedToolKind.builtIn);
      expect(builtIn?.tableId, 'calc');
      expect(builtIn?.toolIdentifier, 'calculator');
      expect(native?.kind, AgentResolvedToolKind.native);
      expect(native?.tableId, 'url');
      expect(native?.toolIdentifier, 'url');
      expect(builtIn?.fullName, 'built_in_calc_calculator');
      expect(native?.fullName, 'native_url_url');
    });

    test('matches configured and composite names exactly', () {
      expect(resolver.resolve('LOAD_SKILL'), isNull);
      expect(resolver.resolve('Built_in_calc_calculator'), isNull);
      expect(resolver.resolve('skill__user__writer__draft'), isNull);
    });

    test('rejects malformed composite names', () {
      for (final name in [
        '',
        'skill__app_native__agents',
        'skill__other__writer__draft',
        'skill__app_native____draft',
        'skill__app_native__agents__',
        'skill__app_native__agents__run__extra',
        'mcp_server_calc',
        'mcp__calc_sum',
        'built_in__calculator',
        'native_url_',
      ]) {
        expect(resolver.resolve(name), isNull, reason: name);
      }
    });
  });

  test('preserves exact lossy skill slug normalization', () {
    expect(generateSkillSlug('  My Café & API  Tool!  '), 'my_caf_api_tool');
    expect(generateSkillSlug('snake_case'), 'snakecase');
    expect(generateSkillSlug('中文'), '');
  });
}
