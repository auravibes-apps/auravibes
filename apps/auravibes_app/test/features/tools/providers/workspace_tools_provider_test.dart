// Required: Existing test and UI helpers keep compact return flow.

// Required: Provider unit tests read scoped providers directly.

import 'package:auravibes_app/data/repositories/workspace_tools_repository.dart';
import 'package:auravibes_app/domain/entities/tool_permission_mode.dart';
import 'package:auravibes_app/features/service_connections/usecases/sync_connector_tool_permissions_usecase.dart';
import 'package:auravibes_app/features/tools/providers/workspace_tools_notifier.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/services/tools/user_tool_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

void _ignoreWorkspaceTools(
  AsyncValue<List<WorkspaceToolEntity>>? _,
  AsyncValue<List<WorkspaceToolEntity>> _,
) {
  final _ = Object();
}

WorkspaceToolEntity _tool({
  String id = 'tool-1',
  String toolId = 'calculator',
  bool isEnabled = true,
  ToolPermissionMode permissionMode = ToolPermissionMode.alwaysAsk,
  String? config,
  String workspaceId = 'ws1',
}) {
  return WorkspaceToolEntity(
    id: id,
    workspaceId: workspaceId,
    toolId: toolId,
    isEnabled: isEnabled,
    permissionMode: permissionMode,
    createdAt: .new(2026),
    updatedAt: .new(2026),
    config: config,
  );
}

class _FakeConnectorSync extends Fake
    implements SyncConnectorToolPermissionsUsecase {
  @override
  Future<void> call({required String workspaceId}) => Future.value();
}

class _FakeWorkspaceToolsRepository implements WorkspaceToolsRepository {
  List<WorkspaceToolEntity> tools = [];
  List<String> removedIds = [];
  Map<String, WorkspaceToolEntity> updatedTools = {};
  List<String> resetWorkspaceIds = [];
  bool removeResult = true;

  @override
  Future<List<WorkspaceToolEntity>> getWorkspaceTools(
    String workspaceId,
  ) async => tools.where((tool) => tool.workspaceId == workspaceId).toList();

  @override
  Future<WorkspaceToolEntity> setWorkspaceToolEnabled(
    String workspaceId,
    String toolType, {
    required bool isEnabled,
  }) async {
    final tool = tools.firstWhere((t) => t.toolId == toolType);
    final updated = tool.copyWith(isEnabled: isEnabled);
    tools = tools.map((t) => t.id == tool.id ? updated : t).toList();

    return updated;
  }

  @override
  Future<WorkspaceToolEntity> setToolEnabledById(
    String id, {
    required bool isEnabled,
  }) async {
    final tool = tools.firstWhere((t) => t.id == id);
    final updated = tool.copyWith(isEnabled: isEnabled);
    tools = tools.map((t) => t.id == id ? updated : t).toList();
    updatedTools[id] = updated;

    return updated;
  }

  @override
  Future<bool> removeWorkspaceToolById(String id) async {
    removedIds.add(id);

    return removeResult;
  }

  @override
  Future<WorkspaceToolEntity> setToolPermissionMode(
    String id, {
    required ToolPermissionMode permissionMode,
  }) async {
    final tool = tools.firstWhere((t) => t.id == id);
    final updated = tool.copyWith(permissionMode: permissionMode);
    tools = tools.map((t) => t.id == id ? updated : t).toList();
    updatedTools[id] = updated;

    return updated;
  }

  @override
  Future<List<WorkspaceToolEntity>> resetWorkspaceToolPermissions(
    String workspaceId,
  ) async {
    resetWorkspaceIds.add(workspaceId);
    final resetTools = tools
        .where((tool) => tool.workspaceId == workspaceId)
        .map(
          (tool) => tool.copyWith(isEnabled: true, permissionMode: .alwaysAsk),
        )
        .toList();
    final resetById = {for (final tool in resetTools) tool.id: tool};
    tools = tools.map((tool) => resetById[tool.id] ?? tool).toList();
    updatedTools.addAll(resetById);

    return resetTools;
  }

  @override
  Future<List<WorkspaceToolEntity>> patchWorkspaceToolConfig(
    String workspaceId,
    String toolType,
    String? config,
  ) async {
    final tool = tools.firstWhere((t) => t.toolId == toolType);
    final updated = tool.copyWith(config: config);
    updatedTools[tool.id] = updated;

    return [updated];
  }

  @override
  Future<List<WorkspaceToolEntity>> getEnabledWorkspaceTools(
    String workspaceId,
  ) async => tools.where((t) => t.isEnabled).toList();

  @override
  Future<WorkspaceToolEntity?> getWorkspaceTool(
    String workspaceId,
    String toolType,
  ) async => tools.where((t) => t.toolId == toolType).firstOrNull;

  @override
  Future<WorkspaceToolEntity?> getWorkspaceToolByToolName({
    required String toolGroupId,
    required String toolName,
  }) async => null;

  @override
  Future<bool> isWorkspaceToolEnabled(String workspaceId, String toolType) {
    throw UnimplementedError();
  }

  @override
  Future<String?> getWorkspaceToolConfig(String workspaceId, String toolType) {
    throw UnimplementedError();
  }

  @override
  Future<bool> removeWorkspaceTool(String workspaceId, String toolType) {
    throw UnimplementedError();
  }

  @override
  Future<int> getWorkspaceToolsCount(String workspaceId) {
    throw UnimplementedError();
  }

  @override
  Future<int> getEnabledWorkspaceToolsCount(String workspaceId) {
    throw UnimplementedError();
  }

  Future<bool> validateWorkspaceToolSetting(String _, String _) {
    throw UnimplementedError();
  }
}

void main() {
  group('workspaceToolRowProvider', () {
    final fixture = _WorkspaceToolsProviderFixture(
      includeWorkspaceToolIndex: true,
    );

    setUp(fixture.setUp);

    tearDown(fixture.dispose);

    test('returns null when workspace tools is loading', () {
      final container = fixture.container;
      final result = container.read(workspaceToolRowProvider('ws1'));
      expect(result, isNull);
    });

    test('returns null when index is negative', () {
      final repository = fixture.repository;
      final container2 = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(repository),
          workspaceToolIndexProvider.overrideWithValue(-1),
        ],
      );
      addTearDown(container2.dispose);

      final result = container2.read(workspaceToolRowProvider('ws1'));
      expect(result, isNull);
    });
  });

  group('WorkspaceToolsNotifier', () {
    final fixture = _WorkspaceToolsProviderFixture();

    setUp(fixture.setUp);

    tearDown(fixture.dispose);

    test('reset keeps current order and the first update per ID', () async {
      final container = fixture.container;
      final unchanged = _tool(id: 'a', isEnabled: false);
      fixture.repository.tools = [unchanged, _tool(id: 'b', isEnabled: false)];
      final provider = workspaceToolsProvider('ws1');
      final _ = container.listen(provider, _ignoreWorkspaceTools);
      final _ = await container.read(provider.future);
      fixture.repository.tools = [
        _tool(id: 'new'),
        _tool(id: 'b', config: 'first'),
        _tool(id: 'b', config: 'second'),
      ];

      await container.read(provider.notifier).resetToolPermissions();

      final rows = await container.read(provider.future);
      expect(rows, [unchanged, _tool(id: 'b', config: 'first')]);
    });

    test('build loads workspace tools from repository', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1'), _tool(id: 't2', toolId: 'search')];

      final result = await container.read(workspaceToolsProvider('ws1').future);
      expect(result.length, 2);
      expect(result.firstOrNull?.id, 't1');
    });

    test('setToolEnabled updates tool in state', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1')];

      final _ = container.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await container.read(workspaceToolsProvider('ws1').future);

      await container
          .read(workspaceToolsProvider('ws1').notifier)
          .setToolEnabled('t1', isEnabled: false);

      final result = await container.read(workspaceToolsProvider('ws1').future);
      expect(result.firstOrNull?.isEnabled, isFalse);
    });

    test('removeToolById removes tool from state', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1'), _tool(id: 't2')];

      final _ = container.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await container.read(workspaceToolsProvider('ws1').future);

      final success = await container
          .read(workspaceToolsProvider('ws1').notifier)
          .removeToolById('t1');

      expect(success, isTrue);
      expect(repository.removedIds, ['t1']);
    });

    test('setToolPermissionMode updates permission', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1')];

      final _ = container.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await container.read(workspaceToolsProvider('ws1').future);

      await container
          .read(workspaceToolsProvider('ws1').notifier)
          .setToolPermissionMode('t1', permissionMode: .alwaysAllow);

      expect(
        repository.updatedTools['t1']?.permissionMode,
        ToolPermissionMode.alwaysAllow,
      );
    });

    test(
      'resetToolPermissions restores defaults for current workspace',
      () async {
        final repository = fixture.repository;
        final container = fixture.container;
        repository.tools = [
          _tool(id: 'current', isEnabled: false, permissionMode: .alwaysAllow),
          _tool(
            id: 'other',
            isEnabled: false,
            permissionMode: .alwaysDeny,
            workspaceId: 'other-workspace',
          ),
        ];

        final _ = container.listen(
          workspaceToolsProvider('ws1'),
          _ignoreWorkspaceTools,
          fireImmediately: true,
        );
        final _ = await container.read(workspaceToolsProvider('ws1').future);

        await container
            .read(workspaceToolsProvider('ws1').notifier)
            .resetToolPermissions();

        expect(repository.resetWorkspaceIds, ['ws1']);
        expect(repository.tools.first.isEnabled, isTrue);
        expect(
          repository.tools.first.permissionMode,
          ToolPermissionMode.alwaysAsk,
        );
        expect(repository.tools.last.isEnabled, isFalse);
        expect(
          repository.tools.last.permissionMode,
          ToolPermissionMode.alwaysDeny,
        );
      },
    );

    test('addTool enables tool and invalidates self', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1', isEnabled: false)];

      final _ = container.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await container.read(workspaceToolsProvider('ws1').future);

      await container
          .read(workspaceToolsProvider('ws1').notifier)
          .addTool(.calculator);

      expect(repository.tools.first.isEnabled, isTrue);
    });

    test('updateToolConfig patches config and replaces tool', () async {
      final repository = fixture.repository;
      final container = fixture.container;
      repository.tools = [_tool(id: 't1')];

      final _ = container.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await container.read(workspaceToolsProvider('ws1').future);

      await container
          .read(workspaceToolsProvider('ws1').notifier)
          .updateToolConfig('calculator', '{"key":"val"}');

      expect(repository.updatedTools['t1']?.config, '{"key":"val"}');
    });

    test('removeToolById returns false when repository fails', () async {
      final failRepo = _FakeWorkspaceToolsRepository()
        ..tools = [_tool(id: 't1')]
        ..removeResult = false;

      final failContainer = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(failRepo),
        ],
      );
      addTearDown(failContainer.dispose);

      final _ = failContainer.listen(
        workspaceToolsProvider('ws1'),
        _ignoreWorkspaceTools,
        fireImmediately: true,
      );
      final _ = await failContainer.read(workspaceToolsProvider('ws1').future);

      final success = await failContainer
          .read(workspaceToolsProvider('ws1').notifier)
          .removeToolById('t1');

      expect(success, isFalse);
    });
  });

  group('workspaceToolRowProvider', () {
    test('returns null when index equals list length', () {
      final repository = _FakeWorkspaceToolsRepository()
        ..tools = [_tool(id: 't1')];
      final container2 = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(repository),
          workspaceToolIndexProvider.overrideWithValue(1),
        ],
      );
      addTearDown(container2.dispose);

      final result = container2.read(workspaceToolRowProvider('ws1'));
      expect(result, isNull);
    });

    test('returns tool at valid index', () async {
      final repository = _FakeWorkspaceToolsRepository()
        ..tools = [_tool(id: 't1'), _tool(id: 't2')];
      final container2 = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(repository),
          workspaceToolIndexProvider.overrideWithValue(0),
        ],
      );
      addTearDown(container2.dispose);

      final _ = await container2.read(workspaceToolsProvider('ws1').future);
      final result = container2.read(workspaceToolRowProvider('ws1'));
      expect(result, isNotNull);
      expect((result ?? fail('Expected result to be non-null')).id, 't1');
    });
  });

  group('availableToolsToAddProvider', () {
    test('excludes already-added built-in tools', () async {
      final repository = _FakeWorkspaceToolsRepository()
        ..tools = [_tool(id: 't1')];
      final container = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        availableToolsToAddProvider('ws1').future,
      );
      expect(result, isEmpty);
    });

    test('includes tools not yet added', () async {
      final repository = _FakeWorkspaceToolsRepository()
        ..tools = [_tool(id: 't1', toolId: 'search')];
      final container = ProviderContainer(
        overrides: [
          syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
            _FakeConnectorSync(),
          ),
          workspaceSessionProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ),
          workspaceSessionForRouteProvider.overrideWith(
            (_, _) async => const WorkspaceSession(
              LocalWorkspaceRef(localWorkspaceId: 'ws1'),
            ),
          ),
          workspaceToolsRepositoryProvider(
            const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
          ).overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        availableToolsToAddProvider('ws1').future,
      );
      expect(result, contains(UserToolType.calculator));
    });
  });
}

class _WorkspaceToolsProviderFixture({
  final bool includeWorkspaceToolIndex = false,
}) {
  _FakeWorkspaceToolsRepository? _repository;
  ProviderContainer? _container;

  _FakeWorkspaceToolsRepository get repository =>
      _repository ?? fail('Expected repository to be initialized');

  ProviderContainer get container =>
      _container ?? fail('Expected container to be initialized');

  void setUp() {
    final repository = _FakeWorkspaceToolsRepository();
    _repository = repository;
    _container = .new(
      overrides: [
        syncConnectorToolPermissionsUsecaseProvider.overrideWithValue(
          _FakeConnectorSync(),
        ),
        workspaceSessionForRouteProvider.overrideWith(
          (_, _) async => const WorkspaceSession(
            LocalWorkspaceRef(localWorkspaceId: 'ws1'),
          ),
        ),
        workspaceToolsRepositoryProvider(
          const WorkspaceSession(LocalWorkspaceRef(localWorkspaceId: 'ws1')),
        ).overrideWithValue(repository),
        if (includeWorkspaceToolIndex)
          workspaceToolIndexProvider.overrideWithValue(0),
      ],
    );
  }

  void dispose() {
    _container?.dispose();
    _container = null;
    _repository = null;
  }
}
