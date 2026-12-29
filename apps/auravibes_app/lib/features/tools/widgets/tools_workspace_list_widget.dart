// Required: Existing code repeats lookups where extraction adds noise.

import 'dart:async';

import 'package:auravibes_app/domain/entities/tool_permission_mode.dart';
import 'package:auravibes_app/features/tools/models/tools_group_with_tools.dart';
import 'package:auravibes_app/features/tools/models/tools_sort.dart';
import 'package:auravibes_app/features/tools/notifiers/grouped_tools_notifier.dart';
import 'package:auravibes_app/features/tools/notifiers/tools_list_view_notifier.dart';
import 'package:auravibes_app/features/tools/providers/workspace_tools_notifier.dart';
import 'package:auravibes_app/features/tools/widgets/tools_empty_state.dart';
import 'package:auravibes_app/features/tools/widgets/tools_group_card.dart';
import 'package:auravibes_app/features/tools/widgets/tools_search.dart';
import 'package:auravibes_app/features/tools/widgets/tools_search_empty_state.dart';
import 'package:auravibes_app/features/tools/widgets/tools_search_input.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/utils/string_extensions.dart';
import 'package:auravibes_app/widgets/management_list_feedback.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

final _logger = Logger('tools_workspace_list');

enum _ToolsDeleteTargetKind { group, tool }

typedef _ToolsDeleteTarget = ({
  _ToolsDeleteTargetKind kind,
  String id,
  String key,
  String label,
});

typedef _ToolSelectionChanged = void Function(
  String key,
  ({bool isSelected}) change,
);

typedef _ToolsWorkspaceHooks = ({
  ToolsListViewState view,
  ToolsListViewNotifier notifier,
  ValueNotifier<Set<String>> selectedKeys,
  ValueNotifier<bool> isDeleting,
});

typedef _ToolsFilterState = ({
  String searchQuery,
  ToolsSort sort,
  ValueChanged<String> onSearchChanged,
  ValueChanged<ToolsSort> onSortChanged,
});

typedef _ToolsSelectionData = ({
  Set<String> selectedKeys,
  int selectedCount,
  int hiddenSelectedCount,
  int selectableCount,
  bool allVisibleSelected,
  bool isDeleting,
});

typedef _ToolsSelectionCallbacks = ({
  VoidCallback onSelectAll,
  VoidCallback onClear,
  VoidCallback onDelete,
  _ToolSelectionChanged onSelectionChanged,
});

typedef _ToolsSelectionSnapshot = ({
  List<_ToolsDeleteTarget> visibleTargets,
  List<_ToolsDeleteTarget> selectedTargets,
  int hiddenSelectedCount,
  bool allVisibleSelected,
});

typedef _ToolsWorkspaceViewState = ({
  AsyncValue<List<ToolsGroupWithTools>> groupedToolsAsync,
  String workspaceId,
  _ToolsFilterState filter,
  _ToolsSelectionData selection,
  _ToolsSelectionCallbacks actions,
});

typedef _ToolsWorkspaceRuntime = ({
  AsyncValue<List<ToolsGroupWithTools>> groupedToolsAsync,
  _ToolsWorkspaceHooks hooks,
  _ToolsSelectionSnapshot snapshot,
});

/// Widget that displays workspace tools organized by groups.
///
/// Shows the Built-in Tools default group, MCP groups with connection status,
/// and custom tool groups. Groups and tools support deterministic name and
/// enabled-first sorting.
class const ToolsWorkspaceListWidget({
  required final String workspaceId,
  super.key,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => _ToolsWorkspaceListState(
    state: _useToolsWorkspaceViewState(context, ref, workspaceId),
  );
}

_ToolsWorkspaceViewState _useToolsWorkspaceViewState(
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
) {
  final runtime = _useToolsWorkspaceRuntime(ref, workspaceId);

  return _toolsWorkspaceViewState((
    context: context,
    ref: ref,
    workspaceId: workspaceId,
    runtime: runtime,
  ));
}

_ToolsWorkspaceRuntime _useToolsWorkspaceRuntime(
  WidgetRef ref,
  String workspaceId,
) {
  final groupedToolsAsync = ref.watch(groupedToolsProvider(workspaceId));
  final hooks = _useToolsWorkspaceHooks(ref, workspaceId);
  final groups = groupedToolsAsync.value ?? const <ToolsGroupWithTools>[];

  return (
    groupedToolsAsync: groupedToolsAsync,
    hooks: hooks,
    snapshot: _toolsSelectionSnapshot(groups, hooks),
  );
}

typedef _ToolsWorkspaceViewRequest = ({
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  _ToolsWorkspaceRuntime runtime,
});

_ToolsWorkspaceViewState _toolsWorkspaceViewState(
  _ToolsWorkspaceViewRequest request,
) {
  final runtime = request.runtime;

  return (
    groupedToolsAsync: runtime.groupedToolsAsync,
    workspaceId: request.workspaceId,
    filter: _toolsFilterState(runtime.hooks),
    selection: _toolsSelectionData(runtime.hooks, runtime.snapshot),
    actions: _toolsSelectionActions(_toolsSelectionActionsRequest(request)),
  );
}

_ToolsSelectionActionsRequest _toolsSelectionActionsRequest(
  _ToolsWorkspaceViewRequest request,
) => (
  context: request.context,
  ref: request.ref,
  workspaceId: request.workspaceId,
  hooks: request.runtime.hooks,
  snapshot: request.runtime.snapshot,
);

_ToolsWorkspaceHooks _useToolsWorkspaceHooks(
  WidgetRef ref,
  String workspaceId,
) => (
  view: ref.watch(toolsListViewProvider(workspaceId)),
  notifier: ref.read(toolsListViewProvider(workspaceId).notifier),
  selectedKeys: useState(<String>{}),
  isDeleting: useState(false),
);

_ToolsFilterState _toolsFilterState(_ToolsWorkspaceHooks hooks) => (
  searchQuery: hooks.view.searchQuery,
  sort: hooks.view.sort,
  onSearchChanged: hooks.notifier.setSearchQuery,
  onSortChanged: hooks.notifier.setSort,
);

_ToolsSelectionSnapshot _toolsSelectionSnapshot(
  List<ToolsGroupWithTools> groups,
  _ToolsWorkspaceHooks hooks,
) {
  final visibleTargets = _visibleToolsDeleteTargets(groups, hooks);
  final selectedKeys = hooks.selectedKeys.value;
  final selectedTargets = _selectedToolsDeleteTargets(groups, selectedKeys);

  return (
    visibleTargets: visibleTargets,
    selectedTargets: selectedTargets,
    hiddenSelectedCount:
        selectedTargets.length -
        _selectedVisibleToolsTargetCount(visibleTargets, selectedKeys),
    allVisibleSelected: _allToolsTargetsSelected(visibleTargets, selectedKeys),
  );
}

int _selectedVisibleToolsTargetCount(
  List<_ToolsDeleteTarget> targets,
  Set<String> selectedKeys,
) => targets.where((target) => selectedKeys.contains(target.key)).length;

List<_ToolsDeleteTarget> _visibleToolsDeleteTargets(
  List<ToolsGroupWithTools> groups,
  _ToolsWorkspaceHooks hooks,
) => _toolsDeleteTargets(
  _sortWorkspaceGroups(
    _filterWorkspaceGroups(groups, hooks.view.searchQuery),
    hooks.view.sort,
  ),
);

List<_ToolsDeleteTarget> _selectedToolsDeleteTargets(
  List<ToolsGroupWithTools> groups,
  Set<String> selectedKeys,
) =>
    _toolsDeleteTargets(_filterWorkspaceGroups(groups, ''))
        .where((target) => selectedKeys.contains(target.key))
        .toList();

bool _allToolsTargetsSelected(
  List<_ToolsDeleteTarget> targets,
  Set<String> selectedKeys,
) {
  return targets.isNotEmpty &&
      targets.every((target) => selectedKeys.contains(target.key));
}

_ToolsSelectionData _toolsSelectionData(
  _ToolsWorkspaceHooks hooks,
  _ToolsSelectionSnapshot snapshot,
) => (
  selectedKeys: hooks.selectedKeys.value,
  selectedCount: snapshot.selectedTargets.length,
  hiddenSelectedCount: snapshot.hiddenSelectedCount,
  selectableCount: snapshot.visibleTargets.length,
  allVisibleSelected: snapshot.allVisibleSelected,
  isDeleting: hooks.isDeleting.value,
);

typedef _ToolsSelectionActionsRequest = ({
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  _ToolsWorkspaceHooks hooks,
  _ToolsSelectionSnapshot snapshot,
});

_ToolsSelectionCallbacks _toolsSelectionActions(
  _ToolsSelectionActionsRequest request,
) => (
  onSelectAll: _toolsSelectAllCallback(request),
  onClear: _toolsClearSelectionCallback(request),
  onDelete: _toolsDeleteSelectedCallback(request),
  onSelectionChanged: _toolsSelectionChangedCallback(request),
);

VoidCallback _toolsSelectAllCallback(_ToolsSelectionActionsRequest request) =>
    () => _toggleAllVisibleTools(
      request.hooks.selectedKeys,
      request.snapshot.visibleTargets,
      request.snapshot.allVisibleSelected,
    );

VoidCallback _toolsClearSelectionCallback(
  _ToolsSelectionActionsRequest request,
) =>
    () => request.hooks.selectedKeys.value = <String>{};

VoidCallback _toolsDeleteSelectedCallback(
  _ToolsSelectionActionsRequest request,
) =>
    () => unawaited(
      _confirmDeleteSelectedTools(_toolsBulkDeleteRequest(request)),
    );

_ToolsBulkDeleteRequest _toolsBulkDeleteRequest(
  _ToolsSelectionActionsRequest request,
) => (
  context: request.context,
  ref: request.ref,
  workspaceId: request.workspaceId,
  selectedTargets: request.snapshot.selectedTargets,
  hiddenSelectedCount: request.snapshot.hiddenSelectedCount,
  selectedKeys: request.hooks.selectedKeys,
  isDeleting: request.hooks.isDeleting,
);

_ToolSelectionChanged _toolsSelectionChangedCallback(
  _ToolsSelectionActionsRequest request,
) =>
    (key, change) => _setToolTargetSelected(
      request.hooks.selectedKeys,
      key,
      change.isSelected,
    );

class const _ToolsWorkspaceListState({
  required final _ToolsWorkspaceViewState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (state.groupedToolsAsync.value?.isNotEmpty == true ||
          state.filter.searchQuery.isNotEmpty)
        _ToolsListControls(state: state),
      _OptionalToolsSelectionActions(state: state),
      Expanded(child: _ToolsListResult(state: state)),
    ],
  );
}

class const _ToolsListControls({required final _ToolsWorkspaceViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filter = state.filter;

    return Column(
      children: [
        ToolsSearchInput(
          onChanged: filter.onSearchChanged,
          searchQuery: filter.searchQuery,
        ),
        _ToolsManagementRow(
          filter: filter,
          selection: state.selection,
          actions: state.actions,
        ),
      ],
    );
  }
}

class const _OptionalToolsSelectionActions({
  required final _ToolsWorkspaceViewState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selection = state.selection;
    final actions = state.actions;
    if (selection.selectedCount == 0) return const SizedBox.shrink();

    return _ToolsSelectionActions(
      count: selection.selectedCount,
      hiddenCount: selection.hiddenSelectedCount,
      isDeleting: selection.isDeleting,
      onDelete: actions.onDelete,
      onClear: actions.onClear,
    );
  }
}

class const _ToolsListResult({required final _ToolsWorkspaceViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (state.groupedToolsAsync) {
    AsyncValue(isLoading: true, value: final groups?) => _ToolsGroupListOrEmpty(
      groups: groups,
      state: state,
    ),
    AsyncLoading() => const _ToolsLoading(),
    AsyncData(value: final groups) => _ToolsGroupListOrEmpty(
      groups: groups,
      state: state,
    ),
    AsyncError() => _ToolsError(workspaceId: state.workspaceId),
  };
}

class const _ToolsManagementRow({
  required final _ToolsFilterState filter,
  required final _ToolsSelectionData selection,
  required final _ToolsSelectionCallbacks actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.auraTheme.fromSpacing(.sm);

    return Padding(
      padding: EdgeInsets.only(left: spacing, top: spacing, right: spacing),
      child: _ToolsManagementControls(
        filter: filter,
        selection: selection,
        onSelectAll: actions.onSelectAll,
        spacing: spacing,
      ),
    );
  }
}

class const _ToolsManagementControls({
  required final _ToolsFilterState filter,
  required final _ToolsSelectionData selection,
  required final VoidCallback onSelectAll,
  required final double spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ToolsManagementLayout(
      compact: constraints.maxWidth < 520,
      filter: filter,
      selection: selection,
      onSelectAll: onSelectAll,
      spacing: spacing,
    ),
  );
}

class const _ToolsManagementLayout({
  required final bool compact,
  required final _ToolsFilterState filter,
  required final _ToolsSelectionData selection,
  required final VoidCallback onSelectAll,
  required final double spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sort = _ToolsSortSelector(
      filter: filter,
      isDeleting: selection.isDeleting,
    );
    final selectAll = _ToolsSelectAllButton(
      selection: selection,
      onPressed: onSelectAll,
    );

    return compact
        ? _CompactToolsManagementControls(
            sort: sort,
            selectAll: selectAll,
            spacing: spacing,
          )
        : _WideToolsManagementControls(
            sort: sort,
            selectAll: selectAll,
            spacing: spacing,
          );
  }
}

class const _CompactToolsManagementControls({
  required final Widget sort,
  required final Widget selectAll,
  required final double spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      sort,
      SizedBox(height: spacing),
      Align(alignment: .centerRight, child: selectAll),
    ],
  );
}

class const _WideToolsManagementControls({
  required final Widget sort,
  required final Widget selectAll,
  required final double spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .end,
    children: [
      Expanded(child: sort),
      SizedBox(width: spacing),
      selectAll,
    ],
  );
}

class const _ToolsSortSelector({
  required final _ToolsFilterState filter,
  required final bool isDeleting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraDropdownSelector<ToolsSort>(
    options: _toolsSortOptions,
    key: const ValueKey('tools-sort'),
    value: filter.sort,
    onChanged: _toolsSortChanged(filter),
    label: const TextLocale(LocaleKeys.common_sort_by),
    isEnabled: !isDeleting,
    semanticLabel: LocaleKeys.common_sort_by.tr(context: context),
  );
}

ValueChanged<ToolsSort?> _toolsSortChanged(_ToolsFilterState filter) =>
    (value) {
      if (value != null) filter.onSortChanged(value);
    };

class const _ToolsSelectAllButton({
  required final _ToolsSelectionData selection,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: TextLocale(
      selection.allVisibleSelected
          ? LocaleKeys.common_deselect_all
          : LocaleKeys.common_select_all,
    ),
    key: const ValueKey('tools-select-all'),
    size: .small,
    disabled: selection.selectableCount == 0 || selection.isDeleting,
  );
}

const _toolsSortOptions = <AuraDropdownOption<ToolsSort>>[
  AuraDropdownOption(
    value: ToolsSort.name,
    child: TextLocale(LocaleKeys.common_sort_name_ascending),
  ),
  AuraDropdownOption(
    value: ToolsSort.enabled,
    child: TextLocale(LocaleKeys.common_sort_enabled_first),
  ),
];

class const _ToolsSelectionActions({
  required final int count,
  required final int hiddenCount,
  required final bool isDeleting,
  required final VoidCallback onDelete,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.auraTheme.fromSpacing(.sm);

    return Padding(
      padding: EdgeInsets.only(left: spacing, top: spacing, right: spacing),
      child: _ToolsSelectionActionRow(
        count: count,
        hiddenCount: hiddenCount,
        isDeleting: isDeleting,
        onDelete: onDelete,
        onClear: onClear,
        spacing: spacing,
      ),
    );
  }
}

class const _ToolsSelectionActionRow({
  required final int count,
  required final int hiddenCount,
  required final bool isDeleting,
  required final VoidCallback onDelete,
  required final VoidCallback onClear,
  required final double spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _ToolsSelectedCount(count: count, hiddenCount: hiddenCount),
      ),
      _ToolsDeleteSelectedButton(isDeleting: isDeleting, onPressed: onDelete),
      SizedBox(width: spacing),
      _ToolsClearSelectionButton(isDeleting: isDeleting, onPressed: onClear),
    ],
  );
}

class const _ToolsSelectedCount({
  required final int count,
  required final int hiddenCount,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraText(
    child: Text(
      ManagementListFeedback.selectionText(
        context,
        selectedCount: count,
        hiddenCount: hiddenCount,
      ),
    ),
    style: .bodySmall,
  );
}

class const _ToolsDeleteSelectedButton({
  required final bool isDeleting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: const TextLocale(LocaleKeys.common_delete_selected),
    key: const ValueKey('tools-delete-selected'),
    size: .small,
    isLoading: isDeleting,
  );
}

class const _ToolsClearSelectionButton({
  required final bool isDeleting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraIconButton(
    icon: Icons.close,
    onPressed: isDeleting ? null : onPressed,
    size: .small,
    tooltip: LocaleKeys.common_clear_selection.tr(context: context),
  );
}

class const _ToolsLoading() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Center(child: AuraSpinner());
}

class const _ToolsGroupListOrEmpty({
  required final List<ToolsGroupWithTools> groups,
  required final _ToolsWorkspaceViewState state,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (groups.isEmpty && state.filter.searchQuery.trim().isEmpty) {
      return _ToolsWorkspaceEmptyState(workspaceId: state.workspaceId);
    }

    return _FilteredToolsGroupList(
      groups: _visibleWorkspaceGroups(groups, state.filter),
      state: state,
    );
  }
}

class const _ToolsWorkspaceEmptyState({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionForRouteProvider(workspaceId));

    return ToolsEmptyState(
      hint: switch (session.value?.capabilities.nativeTools) {
        true => const TextLocale(LocaleKeys.tools_screen_add_tools_hint),
        false => const TextLocale(
          LocaleKeys.connection_setup_native_tools_restriction,
        ),
        null => null,
      },
    );
  }
}

List<_WorkspaceToolsGroupResult> _visibleWorkspaceGroups(
  List<ToolsGroupWithTools> groups,
  _ToolsFilterState filter,
) => _sortWorkspaceGroups(
  _filterWorkspaceGroups(groups, filter.searchQuery),
  filter.sort,
);

class const _FilteredToolsGroupList({
  required final List<_WorkspaceToolsGroupResult> groups,
  required final _ToolsWorkspaceViewState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const ToolsSearchEmptyState();

    return _ToolsGroupList(
      groups: groups,
      workspaceId: state.workspaceId,
      selectedKeys: state.selection.selectedKeys,
      isDeleting: state.selection.isDeleting,
      onSelectionChanged: state.actions.onSelectionChanged,
    );
  }
}

class const _ToolsError({required final String workspaceId})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AuraColumn(
    children: [
      const TextLocale('connection_setup.tools_load_error'),
      AuraButton(
        onPressed: () => _retry(ref),
        child: const TextLocale(LocaleKeys.route_state_retry),
      ),
    ],
  );
  void _retry(WidgetRef ref) {
    ref
      ..invalidate(workspaceToolsProvider(workspaceId))
      ..invalidate(groupedToolsProvider(workspaceId));
  }
}

class const _ToolsGroupList({
  required final List<_WorkspaceToolsGroupResult> groups,
  required final String workspaceId,
  required final Set<String> selectedKeys,
  required final bool isDeleting,
  required final void Function(String key, ({bool isSelected}) change)
  onSelectionChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        vertical: context.auraTheme.fromSpacing(.sm),
      ),
      itemBuilder: _itemBuilder,
      findChildIndexCallback: _findChildIndex,
      itemCount: groups.length,
    );
  }

  int? _findChildIndex(Key key) {
    for (var index = 0; index < groups.length; index++) {
      if (key == _toolsGroupKey(groups[index].group)) return index;
    }

    return null;
  }

  Widget _itemBuilder(BuildContext _, int index) {
    final result = groups[index];

    return ToolsGroupCard(
      groupWithTools: result.group,
      workspaceId: workspaceId,
      selectedTargetKeys: selectedKeys,
      isDeleting: isDeleting,
      onSelectionChanged: onSelectionChanged,
      visibleTools: result.tools,
      key: _toolsGroupKey(result.group),
    );
  }
}

Key _toolsGroupKey(ToolsGroupWithTools group) =>
    ValueKey('tools-group-${_workspaceGroupId(group)}');

typedef _WorkspaceToolsGroupResult = ({
  ToolsGroupWithTools group,
  List<WorkspaceToolEntity> tools,
});

List<_WorkspaceToolsGroupResult> _sortWorkspaceGroups(
  List<_WorkspaceToolsGroupResult> groups,
  ToolsSort sort,
) => groups.map((result) => _sortWorkspaceGroupTools(result, sort)).toList()
  ..sort((left, right) => _compareToolGroups(left.group, right.group, sort));

_WorkspaceToolsGroupResult _sortWorkspaceGroupTools(
  _WorkspaceToolsGroupResult result,
  ToolsSort sort,
) => (
  group: result.group,
  tools: List<WorkspaceToolEntity>.of(result.tools)
    ..sort((left, right) => _compareTools(left, right, sort)),
);

int _compareToolGroups(
  ToolsGroupWithTools left,
  ToolsGroupWithTools right,
  ToolsSort sort,
) {
  if (sort == ToolsSort.enabled && left.isEnabled != right.isEnabled) {
    return left.isEnabled ? -1 : 1;
  }
  final nameComparison = _workspaceGroupDisplayName(left)
      .toLowerCase()
      .compareTo(_workspaceGroupDisplayName(right).toLowerCase());
  if (nameComparison != 0) return nameComparison;

  return _workspaceGroupId(left).compareTo(_workspaceGroupId(right));
}

int _compareTools(
  WorkspaceToolEntity left,
  WorkspaceToolEntity right,
  ToolsSort sort,
) {
  if (sort == ToolsSort.enabled && left.isEnabled != right.isEnabled) {
    return left.isEnabled ? -1 : 1;
  }
  final nameComparison = _workspaceToolDisplayName(left)
      .toLowerCase()
      .compareTo(_workspaceToolDisplayName(right).toLowerCase());
  if (nameComparison != 0) return nameComparison;

  return left.id.compareTo(right.id);
}

String _workspaceGroupDisplayName(ToolsGroupWithTools group) =>
    group.localizedDisplayNameKey?.tr() ?? group.group?.name ?? '';

String _workspaceGroupId(ToolsGroupWithTools group) =>
    group.group?.id ?? 'default:${group.defaultGroupType?.name ?? 'builtIn'}';

String _workspaceToolDisplayName(WorkspaceToolEntity tool) =>
    tool.toolId.toHumanReadable();

List<_ToolsDeleteTarget> _toolsDeleteTargets(
  List<_WorkspaceToolsGroupResult> groups,
) => groups.expand(_toolsDeleteTargetsForGroup).toList();

Iterable<_ToolsDeleteTarget> _toolsDeleteTargetsForGroup(
  _WorkspaceToolsGroupResult result,
) sync* {
  final group = result.group;
  final entity = group.group;
  if (group.isMcpGroup && entity != null) {
    yield _toolsGroupDeleteTarget(group, entity.id);

    return;
  }

  yield* result.tools.where((tool) => !tool.isNative).map(_toolDeleteTarget);
}

_ToolsDeleteTarget _toolsGroupDeleteTarget(
  ToolsGroupWithTools group,
  String id,
) => (
  kind: _ToolsDeleteTargetKind.group,
  id: id,
  key: 'group:$id',
  label: _workspaceGroupDisplayName(group),
);

_ToolsDeleteTarget _toolDeleteTarget(WorkspaceToolEntity tool) => (
  kind: _ToolsDeleteTargetKind.tool,
  id: tool.id,
  key: 'tool:${tool.id}',
  label: _workspaceToolDisplayName(tool),
);

void _setToolTargetSelected(
  ValueNotifier<Set<String>> selectedKeys,
  String key,
  bool isSelected,
) {
  final next = Set<String>.of(selectedKeys.value);
  final _ = isSelected ? next.add(key) : next.remove(key);
  selectedKeys.value = next;
}

void _toggleAllVisibleTools(
  ValueNotifier<Set<String>> selectedKeys,
  List<_ToolsDeleteTarget> visibleTargets,
  bool allVisibleSelected,
) {
  final next = Set<String>.of(selectedKeys.value);
  final visibleKeys = visibleTargets.map((target) => target.key);
  if (allVisibleSelected) {
    next.removeAll(visibleKeys);
  } else {
    next.addAll(visibleKeys);
  }
  selectedKeys.value = next;
}

typedef _ToolsBulkDeleteRequest = ({
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  List<_ToolsDeleteTarget> selectedTargets,
  int hiddenSelectedCount,
  ValueNotifier<Set<String>> selectedKeys,
  ValueNotifier<bool> isDeleting,
});

Future<void> _confirmDeleteSelectedTools(
  _ToolsBulkDeleteRequest request,
) async {
  if (request.selectedTargets.isEmpty || request.isDeleting.value) return;
  final confirmed = await _confirmToolsBulkDelete(
    request.context,
    request.selectedTargets.length,
    request.hiddenSelectedCount,
  );
  if (confirmed != true || !request.context.mounted) return;

  await _runToolsBulkDelete(request);
}

Future<bool?> _confirmToolsBulkDelete(
  BuildContext context,
  int selectedCount,
  int hiddenCount,
) => AuraDialogs.confirm(
  context: context,
  title: const TextLocale(LocaleKeys.tools_screen_bulk_delete_title),
  message: ManagementListFeedback.confirmationMessage(
    context,
    LocaleKeys.tools_screen_bulk_delete_confirm,
    selectedCount: selectedCount,
    hiddenCount: hiddenCount,
  ),
  actions: const AuraConfirmDialogActions(
    confirmLabel: TextLocale(LocaleKeys.common_delete),
    cancelLabel: TextLocale(LocaleKeys.common_cancel),
  ),
  isDestructive: true,
);

Future<void> _runToolsBulkDelete(_ToolsBulkDeleteRequest request) async {
  request.isDeleting.value = true;
  final failed = await _deleteSelectedTools(
    request.ref,
    request.workspaceId,
    request.selectedTargets,
  );
  if (!request.context.mounted) return;

  _applyToolsBulkDeleteResult(request, failed);
  if (failed.isEmpty) return;

  await _showToolsBulkDeleteFailures(request, failed);
}

Future<void> _showToolsBulkDeleteFailures(
  _ToolsBulkDeleteRequest request,
  List<_ToolsDeleteTarget> failed,
) async {
  await ManagementListFeedback.showFailuresDialog(
    context: request.context,
    failedItems: failed,
    nameOf: (target) => target.label,
    onRetry: (targets) => _retryToolsBulkDelete(request, targets),
  );
}

Future<List<_ToolsDeleteTarget>> _retryToolsBulkDelete(
  _ToolsBulkDeleteRequest request,
  List<_ToolsDeleteTarget> targets,
) async {
  request.isDeleting.value = true;
  final failed = await _deleteSelectedTools(
    request.ref,
    request.workspaceId,
    targets,
  );
  if (request.context.mounted) _applyToolsBulkDeleteResult(request, failed);

  return failed;
}

void _applyToolsBulkDeleteResult(
  _ToolsBulkDeleteRequest request,
  List<_ToolsDeleteTarget> failed,
) {
  request.isDeleting.value = false;
  request.selectedKeys.value = failed.map((target) => target.key).toSet();
}

Future<List<_ToolsDeleteTarget>> _deleteSelectedTools(
  WidgetRef ref,
  String workspaceId,
  List<_ToolsDeleteTarget> targets,
) async {
  final runtime = _toolsDeleteRuntime(ref, workspaceId);
  final failed = await _deleteToolsTargets(
    runtime,
    _orderedToolsDeleteTargets(targets),
  );
  _invalidateToolsProviders(ref, workspaceId);

  return failed;
}

_ToolsDeleteRuntime _toolsDeleteRuntime(WidgetRef ref, String workspaceId) => (
  groupedTools: ref.read(groupedToolsProvider(workspaceId).notifier),
  workspaceTools: ref.read(workspaceToolsProvider(workspaceId).notifier),
);

List<_ToolsDeleteTarget> _orderedToolsDeleteTargets(
  List<_ToolsDeleteTarget> targets,
) => [
  ...targets.where((target) => target.kind == _ToolsDeleteTargetKind.group),
  ...targets.where((target) => target.kind == _ToolsDeleteTargetKind.tool),
];

Future<List<_ToolsDeleteTarget>> _deleteToolsTargets(
  _ToolsDeleteRuntime runtime,
  List<_ToolsDeleteTarget> targets,
) async {
  final failed = <_ToolsDeleteTarget>[];
  for (final target in targets) {
    if (!await _deleteToolsTarget(runtime, target)) failed.add(target);
  }

  return failed;
}

void _invalidateToolsProviders(WidgetRef ref, String workspaceId) {
  ref
    ..invalidate(groupedToolsProvider(workspaceId))
    ..invalidate(workspaceToolsProvider(workspaceId));
}

typedef _ToolsDeleteRuntime = ({
  GroupedToolsNotifier groupedTools,
  WorkspaceToolsNotifier workspaceTools,
});

Future<bool> _deleteToolsTarget(
  _ToolsDeleteRuntime runtime,
  _ToolsDeleteTarget target,
) async {
  try {
    return switch (target.kind) {
      .group => await runtime.groupedTools.deleteMcpGroup(
        target.id,
        invalidate: false,
      ),
      .tool => await runtime.workspaceTools.removeToolById(target.id),
    };
  } on Object catch (error, stackTrace) {
    _logger.warning(
      'Failed to remove ${target.kind.name} ${target.id}',
      error,
      stackTrace,
    );

    return false;
  }
}

List<_WorkspaceToolsGroupResult> _filterWorkspaceGroups(
  List<ToolsGroupWithTools> groups,
  String query,
) => groups
    .map((group) => _matchingWorkspaceGroup(group, query))
    .whereType<_WorkspaceToolsGroupResult>()
    .toList();

_WorkspaceToolsGroupResult? _matchingWorkspaceGroup(
  ToolsGroupWithTools group,
  String query,
) {
  if (ToolsSearch.matches(query, _workspaceGroupSearchValues(group))) {
    return (group: group, tools: group.tools);
  }

  final matchingTools = _matchingWorkspaceTools(group.tools, query);
  if (matchingTools.isEmpty) return null;

  return (group: group, tools: matchingTools);
}

List<WorkspaceToolEntity> _matchingWorkspaceTools(
  List<WorkspaceToolEntity> tools,
  String query,
) => tools
    .where((tool) => ToolsSearch.matches(query, _toolSearchValues(tool)))
    .toList();

Iterable<String?> _workspaceGroupSearchValues(ToolsGroupWithTools group) => [
  group.group?.name,
  group.group?.id,
  group.mcpServerId,
  group.mcpConnectionState?.server.name,
  group.defaultGroupType?.name,
  group.localizedDisplayNameKey?.tr(),
  if (group.isMcpGroup) 'mcp',
];

Iterable<String?> _toolSearchValues(WorkspaceToolEntity tool) => [
  tool.id,
  tool.toolId,
  tool.toolId.toHumanReadable(),
  tool.description,
  tool.workspaceToolsGroupId,
];
