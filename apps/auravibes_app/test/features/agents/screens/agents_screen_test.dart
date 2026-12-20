import 'package:auravibes_app/domain/entities/agent_entity.dart';
import 'package:auravibes_app/domain/entities/agent_list_query.dart';
import 'package:auravibes_app/features/agents/agent_adapters/agent_repository.dart';
import 'package:auravibes_app/features/agents/providers/agent_list_notifier.dart';
import 'package:auravibes_app/features/agents/providers/agent_repository_providers.dart';
import 'package:auravibes_app/features/agents/screens/agents_screen.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/test_app.dart';

const _workspaceId = 'workspace-1';

void main() {
  testWidgets('switches agent filters at the available-width breakpoint', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpSubject(
      tester,
      _FakeAgentRepository(
        (_) async => AgentListPage(agents: [_agent('a', 'Agent', '')]),
      ),
    );

    // The search field shares the LayoutBuilder's width after outer padding.
    final controlsWidth = tester.getSize(find.byType(AuraInput)).width;
    final outerWidth = 800 - controlsWidth;
    for (final width in [599.0, 600.0, 601.0]) {
      await tester.binding.setSurfaceSize(.new(width + outerWidth, 900));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('app_filter_sheet')),
        width < 600 ? findsWidgets : findsNothing,
      );
      expect(
        find.byType(AuraDropdownSelector<String>),
        width < 600 ? findsNothing : findsNWidgets(2),
      );
    }
  });

  testWidgets('debounces server-backed search and shows no results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final agents = [
      _agent('research', 'Research Agent', 'Use for source gathering'),
      _agent('release', 'Release Agent', 'Use for launch planning'),
    ];
    final repository = _FakeAgentRepository((query) async {
      final search = query.search.trim().toLowerCase();
      if (search.isEmpty) return AgentListPage(agents: agents);

      return AgentListPage(
        agents: agents
            .where(
              (agent) =>
                  agent.name.toLowerCase().contains(search) ||
                  agent.description.toLowerCase().contains(search),
            )
            .toList(),
      );
    });
    await _pumpSubject(tester, repository);

    expect(find.byType(AuraDropdownSelector<String>), findsNWidgets(2));
    expect(find.text('Research Agent'), findsOneWidget);
    await _scrollToAgent(tester, 'Release Agent');
    expect(find.text('Release Agent'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'launch');
    await tester.pump(const Duration(milliseconds: 299));
    expect(repository.queries, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();

    expect(find.text('Release Agent'), findsOneWidget);
    expect(find.text('Research Agent'), findsNothing);

    await tester.enterText(find.byType(EditableText), 'missing');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(find.byIcon(Icons.search_off), findsOneWidget);
    expect(find.text('No agents match these filters'), findsOneWidget);
  });

  testWidgets(
    'compact filter sheet restores values and clears filters but keeps search',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(466, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final agents = [
        _agent('release-enabled', 'Release Agent', 'Launch planning'),
        const AgentListItem(
          id: 'release-disabled',
          name: 'Release Disabled Agent',
          description: 'Launch planning',
          isEnabled: false,
          visibility: .both,
          skillCount: 0,
        ),
      ];
      final repository = _FakeAgentRepository((query) async {
        final search = query.search.trim().toLowerCase();

        return AgentListPage(
          agents: agents
              .where(
                (agent) =>
                    (search.isEmpty ||
                        agent.name.toLowerCase().contains(search) ||
                        agent.description.toLowerCase().contains(search)) &&
                    (query.status == null ||
                        (query.status == .enabled) == agent.isEnabled),
              )
              .toList(),
        );
      });
      await _pumpSubject(tester, repository);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgentsScreen)),
      );
      final notifier = container.read(agentListProvider(_workspaceId).notifier);
      await tester.enterText(find.byType(EditableText), 'release');
      await tester.pump(const Duration(milliseconds: 300));
      final _ = await tester.pumpAndSettle();
      notifier
        ..setType(.chatSelector)
        ..setStatus(.enabled);
      final _ = await tester.pumpAndSettle();

      expect(find.text('Filters (2)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('app_filter_sheet')).first);
      final _ = await tester.pumpAndSettle();
      final filters = tester.widgetList<AuraDropdownSelector<String>>(
        find.byType(AuraDropdownSelector<String>),
      );
      expect(filters.map((filter) => filter.value), ['chat', 'enabled']);

      filters.last.onChanged?.call('disabled');
      final _ = await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<AuraDropdownSelector<String>>(
              find.byType(AuraDropdownSelector<String>),
            )
            .map((filter) => filter.value),
        ['chat', 'disabled'],
      );
      expect(find.text('Release Agent'), findsNothing);
      expect(find.text('Release Disabled Agent'), findsOneWidget);
      expect(find.text('Filters (2)'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      final _ = await tester.pumpAndSettle();
      expect(find.text('Filters (0)'), findsOneWidget);
      expect(find.text('Release Agent'), findsOneWidget);
      expect(find.text('Release Disabled Agent'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      final _ = await tester.pumpAndSettle();

      final state = container
          .read(agentListProvider(_workspaceId))
          .requireValue;
      expect(state.search, 'release');
      expect(state.type, isNull);
      expect(state.status, isNull);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'release',
      );
    },
  );

  testWidgets('shows more pages without replacing loaded agents', (
    tester,
  ) async {
    final repository = _FakeAgentRepository(
      (query) async => query.cursor == null
          ? AgentListPage(
              agents: [_agent('first', 'First Agent', '')],
              nextCursor: 'cursor-1',
            )
          : AgentListPage(agents: [_agent('second', 'Second Agent', '')]),
    );
    await _pumpSubject(tester, repository);

    expect(find.text('First Agent'), findsOneWidget);
    expect(find.text('Show more'), findsOneWidget);

    await tester.tap(find.text('Show more'));
    final _ = await tester.pumpAndSettle();

    await _scrollToAgent(tester, 'Second Agent');
    expect(find.text('Second Agent'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 300));
    final _ = await tester.pumpAndSettle();
    expect(find.text('First Agent'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('preserves the original empty workspace state', (tester) async {
    await _pumpSubject(
      tester,
      _FakeAgentRepository((_) async => const AgentListPage(agents: [])),
    );

    expect(find.text('No agents'), findsOneWidget);
    expect(find.text('Create agent'), findsWidgets);
    expect(find.byType(AuraInput), findsNothing);
  });

  testWidgets('duplicates from the menu, refreshes, and localizes failures', (
    tester,
  ) async {
    final source = _agent('agent-1', 'Helper', 'Use for helper work');
    final agents = <AgentListItem>[source];
    var duplicateCalls = 0;
    final repository = _FakeAgentRepository(
      (_) async => .new(agents: List.of(agents)),
      onDuplicate: (agentId) async {
        expect(agentId, source.id);
        if (duplicateCalls++ == 0) {
          final copy = _agent('agent-copy', 'Helper Copy', source.description);
          agents.add(copy);

          return _entity(copy);
        }
        throw StateError('missing');
      },
    );
    await _pumpSubject(tester, repository);

    await tester.tap(find.byIcon(Icons.more_vert));
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate agent'));
    final _ = await tester.pumpAndSettle();

    expect(duplicateCalls, 1);
    expect(repository.queries, hasLength(2));
    await _scrollToAgent(tester, 'Helper Copy');
    expect(find.text('Helper Copy'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, 300));
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert).first);
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate agent'));
    final _ = await tester.pumpAndSettle();

    expect(duplicateCalls, 2);
    expect(find.text('Unable to duplicate agent'), findsOneWidget);
  });

  testWidgets('updates visibility inline on wide layouts', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var agent = _agent('agent-1', 'Helper', 'Use for helper work');
    var updateCalls = 0;
    final repository = _FakeAgentRepository(
      (_) async => .new(agents: [agent]),
      onGet: (_) async => _entity(agent),
      onUpdateVisibility: (_, visibility) async {
        updateCalls++;
        agent = AgentListItem(
          id: agent.id,
          name: agent.name,
          description: agent.description,
          isEnabled: agent.isEnabled,
          visibility: visibility,
          skillCount: agent.skillCount,
        );

        return _entity(agent);
      },
    );
    await _pumpSubject(tester, repository);

    expect(find.byType(AuraButtonGroup<AgentVisibility>), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_vert));
    final _ = await tester.pumpAndSettle();
    expect(find.byType(PopupMenuItem<String>), findsNWidgets(3));
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Duplicate agent'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tapAt(const Offset(500, 750));
    final _ = await tester.pumpAndSettle();

    await tester.tap(find.text('Sub-agent list'));
    final _ = await tester.pumpAndSettle();

    expect(updateCalls, 1);
    expect(agent.visibility, AgentVisibility.subAgentList);
    expect(find.text('Sub-agent list'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1440, 800));
    await tester.pump();
    expect(find.byType(AuraButtonGroup<AgentVisibility>), findsOneWidget);
  });

  testWidgets('confirms visibility from the mobile bottom sheet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var agent = _agent('agent-1', 'Helper', 'Use for helper work');
    var updateCalls = 0;
    final repository = _FakeAgentRepository(
      (_) async => .new(agents: [agent]),
      onGet: (_) async => _entity(agent),
      onUpdateVisibility: (_, visibility) async {
        updateCalls++;
        agent = AgentListItem(
          id: agent.id,
          name: agent.name,
          description: agent.description,
          isEnabled: agent.isEnabled,
          visibility: visibility,
          skillCount: agent.skillCount,
        );

        return _entity(agent);
      },
    );
    await _pumpSubject(tester, repository);

    final control = find.byKey(const ValueKey('agent-visibility-agent-1'));
    await tester.tap(
      find.descendant(of: control, matching: find.byType(AuraButton)),
    );
    final _ = await tester.pumpAndSettle();

    expect(find.byType(AuraChoicePicker<AgentVisibility>), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-visibility-done')), findsOneWidget);
    expect(updateCalls, 0);

    await tester.tap(find.text('Sub-agent list'));
    await tester.pump();
    expect(updateCalls, 0);

    await tester.tap(find.byKey(const ValueKey('agent-visibility-done')));
    final _ = await tester.pumpAndSettle();

    expect(updateCalls, 1);
    expect(agent.visibility, AgentVisibility.subAgentList);

    await tester.tap(
      find.descendant(of: control, matching: find.byType(AuraButton)),
    );
    final _ = await tester.pumpAndSettle();
    await tester.tap(find.text('Chat selector'));
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    final _ = await tester.pumpAndSettle();

    expect(updateCalls, 1);
    expect(agent.visibility, AgentVisibility.subAgentList);
  });
}

Future<void> _scrollToAgent(WidgetTester tester, String name) async {
  if (find.text(name).evaluate().isNotEmpty) return;
  await tester.drag(find.byType(ListView).last, const Offset(0, -400));
  final _ = await tester.pumpAndSettle();
}

Future<void> _pumpSubject(
  WidgetTester tester,
  AgentRepository repository,
) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(
      TestableApp(
        child: AuraThemeScope(
          theme: .light,
          child: Theme(
            data: .new(),
            child: const AgentsScreen(workspaceId: _workspaceId),
          ),
        ),
        overrides: [agentRepositoryProvider.overrideWith((_, _) => repository)],
        workspaceId: _workspaceId,
      ),
    );
  });
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

AgentListItem _agent(String id, String name, String description) =>
    AgentListItem(
      id: id,
      name: name,
      description: description,
      isEnabled: true,
      visibility: .both,
      skillCount: 0,
    );

AgentEntity _entity(AgentListItem agent) => AgentEntity(
  id: agent.id,
  workspaceId: _workspaceId,
  name: agent.name,
  content: 'Prompt',
  skills: const [],
  createdAt: .utc(2026),
  updatedAt: .utc(2026),
  description: agent.description,
  isEnabled: agent.isEnabled,
  visibility: agent.visibility,
);

class _FakeAgentRepository implements AgentRepository {
  new(this._onList, {this._onDuplicate, this._onGet, this._onUpdateVisibility});

  final queries = <AgentListQuery>[];
  final Future<AgentListPage> Function(AgentListQuery query) _onList;
  final Future<AgentEntity> Function(String agentId)? _onDuplicate;
  final Future<AgentEntity?> Function(String agentId)? _onGet;
  final Future<AgentEntity> Function(
    String agentId,
    AgentVisibility visibility,
  )?
  _onUpdateVisibility;

  @override
  Future<AgentListPage> listAgents(AgentListQuery query) {
    queries.add(query);

    return _onList(query);
  }

  @override
  Future<AgentEntity> createAgent(String workspaceId, AgentToCreate agent) =>
      throw UnimplementedError();

  @override
  Future<AgentEntity> duplicateAgent(String agentId) =>
      _onDuplicate?.call(agentId) ?? (throw UnimplementedError());

  @override
  Future<bool> deleteAgent(String agentId) => throw UnimplementedError();

  @override
  Future<AgentEntity?> getAgentById(String agentId) =>
      _onGet?.call(agentId) ?? (throw UnimplementedError());

  @override
  Future<List<AgentEntity>> getAgentsByWorkspace(String workspaceId) =>
      throw UnimplementedError();

  @override
  Future<AgentEntity> updateAgent(String agentId, AgentToUpdate agent) =>
      throw UnimplementedError();

  @override
  Future<AgentEntity> updateAgentVisibility(
    String agentId,
    AgentVisibility visibility,
  ) =>
      _onUpdateVisibility?.call(agentId, visibility) ??
      (throw UnimplementedError());

  @override
  Stream<List<AgentEntity>> watchAgentsByWorkspace(String workspaceId) =>
      throw UnimplementedError();
}
