// Required: Existing test and UI helpers keep compact return flow.
// Required: UI callbacks stay local to their widgets.
// Required: Feature widgets keep closely related private widgets together.
import 'dart:async';
import 'dart:typed_data';

import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/features/chats/models/conversation_archive_export_preview.dart';
import 'package:auravibes_app/features/chats/models/conversation_list_scope.dart';
import 'package:auravibes_app/features/chats/notifiers/conversation_draft.dart';
import 'package:auravibes_app/features/chats/notifiers/conversation_result.dart';
import 'package:auravibes_app/features/chats/providers/bulk_conversation_actions_provider.dart';
import 'package:auravibes_app/features/chats/providers/cloud_conversation_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_archive_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_archive_state_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_labels_provider.dart';
import 'package:auravibes_app/features/chats/providers/conversation_providers.dart';
import 'package:auravibes_app/features/chats/usecases/bulk_conversation_actions_usecase.dart';
import 'package:auravibes_app/features/chats/usecases/fork_conversation_usecase.dart';
import 'package:auravibes_app/features/chats/widgets/active_sub_agent_status_widget.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_archive_export_review_dialog.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_archive_feedback.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_draft_badge.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_label_badges.dart';
import 'package:auravibes_app/features/chats/widgets/conversation_labels_toolbar.dart';
import 'package:auravibes_app/features/chats/widgets/delete_conversation_confirm_dialog.dart';
import 'package:auravibes_app/features/chats/widgets/rename_conversation_dialog.dart';
import 'package:auravibes_app/features/models/providers/workspace_model_selections_providers.dart';
import 'package:auravibes_app/features/workspaces/providers/workspace_session_provider.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/utils/relative_time_formatter.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

const _conversationPageSize = 20;
const _conversationSearchDebounce = Duration(milliseconds: 300);
const _conversationSearchStatusSize = 16.0;

typedef _ChatListEffectsState = ({
  AsyncValue<List<ConversationEntity>> chatListAsync,
  ValueNotifier<List<ConversationEntity>> loadedChats,
  ValueNotifier<bool> hasMore,
  ValueNotifier<bool> showSearchInput,
});

typedef _ChatListPaginationState = ({
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  String search,
  ConversationListScope scope,
  ValueNotifier<List<ConversationEntity>> loadedChats,
  ValueNotifier<bool> hasMore,
  ValueNotifier<bool> isLoadingMore,
  Set<String> labelIds,
});

class _ChatListViewState {
  new({
    required _ChatListDataState data,
    required _ChatListVisibleData visible,
    required _ChatListActions actions,
    required this.scope,
  }) : chats = visible.chats,
       hasMore = visible.hasMore,
       hasError = data.hasError,
       isLoadingMore = visible.isLoadingMore,
       isSearching = data.isDebouncing || data.isRefreshing,
       isRefreshing = data.isRefreshing,
       onLoadMore = actions.callbacks.onLoadMore,
       onSearchChanged = actions.callbacks.onSearchChanged,
       searchController = actions.input.searchController,
       searchQuery = actions.input.searchText.value,
       selectedLabelIds = actions.input.selectedLabelIds,
       showSearchInput = data.hasSearchInput,
       selectedChats = actions.results.selectedChats,
       isBulkActionRunning = actions.results.isBulkActionRunning,
       onSelectionChanged = _conversationSelectionChanged(
         actions.results.selectedChats,
         actions.results.isBulkActionRunning,
       ),
       workspaceId = actions.workspaceId;

  final List<ConversationEntity> chats;
  final bool hasMore;
  final bool hasError;
  final bool isLoadingMore;
  final bool isSearching;
  final bool isRefreshing;
  final VoidCallback onLoadMore;
  final ValueChanged<String> onSearchChanged;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueNotifier<Set<String>> selectedLabelIds;
  final bool showSearchInput;
  final ValueNotifier<Map<String, ConversationEntity>> selectedChats;
  final ValueNotifier<bool> isBulkActionRunning;
  final _ChatListSelectionChanged onSelectionChanged;
  final String workspaceId;
  final ConversationListScope scope;
}

typedef _ChatListHookState = ({
  _ChatListInputState input,
  _ChatListResultsState results,
  String normalizedSearch,
  String? debouncedSearch,
  AsyncValue<List<ConversationEntity>> chatListAsync,
});

typedef _ChatListInputState = ({
  TextEditingController searchController,
  ValueNotifier<String> searchText,
  ValueNotifier<Set<String>> selectedLabelIds,
  ValueNotifier<bool> showSearchInput,
});

typedef _ChatListResultsState = ({
  ValueNotifier<List<ConversationEntity>> loadedChats,
  ValueNotifier<bool> hasMore,
  ValueNotifier<bool> isLoadingMore,
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  ValueNotifier<bool> isBulkActionRunning,
});

typedef _ChatListDataState = ({
  String databaseSearch,
  List<ConversationEntity>? fetchedChats,
  bool isRefreshing,
  bool hasError,
  bool isDebouncing,
  bool hasSearchInput,
  bool fetchedHasMore,
});

typedef _ChatListRuntimeState = ({
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  ConversationListScope scope,
  _ChatListHookState hooks,
});

typedef _ChatListVisibleData = ({
  List<ConversationEntity> chats,
  bool hasMore,
  bool isLoadingMore,
});

typedef _ChatListActions = ({
  _ChatListActionCallbacks callbacks,
  _ChatListInputState input,
  _ChatListResultsState results,
  String workspaceId,
});

typedef _ChatListActionCallbacks = ({
  VoidCallback onLoadMore,
  ValueChanged<String> onSearchChanged,
});

typedef _ChatListSelectionChanged = void Function(
  ConversationEntity chat, {
  required bool selected,
});

typedef _ChatTileSelectionCallbacks = ({
  VoidCallback? onTap,
  ValueChanged<bool>? onSelectionChanged,
});

typedef _ChatTileCallbacks = ({
  _ChatTileActionCallbacks actions,
  VoidCallback onMenuToggle,
  _ChatTileSelectionCallbacks selection,
});

typedef _ChatTileActionCallbacks = ({
  VoidCallback onFork,
  VoidCallback onDelete,
  VoidCallback onArchiveStateChange,
  VoidCallback onTogglePin,
  VoidCallback onRename,
  VoidCallback onAssignLabels,
});

typedef _ChatTileSelectionState = ({
  bool isSelected,
  bool isSelectionMode,
  bool isSelectionEnabled,
  ValueChanged<bool> onSelectionChanged,
});

Dispose? _resetSearchEffect(_ChatListResultsState results) {
  results.hasMore.value = false;
  results.loadedChats.value = [];
  results.isLoadingMore.value = false;

  return null;
}

Dispose? _updateFirstPageEffect(_ChatListEffectsState state) {
  if (state.chatListAsync case AsyncData(:final value)) {
    state.loadedChats.value = value.take(_conversationPageSize).toList();
    state.hasMore.value = value.length > _conversationPageSize;
    if (value.isNotEmpty) state.showSearchInput.value = true;
  }

  return null;
}

Future<void> _loadMoreConversations(_ChatListPaginationState state) async {
  final isLoadingMore = state.isLoadingMore;
  if (isLoadingMore.value || !state.hasMore.value) return;
  isLoadingMore.value = true;
  await _loadNextConversationPage(state, isLoadingMore);
}

Future<void> _loadNextConversationPage(
  _ChatListPaginationState state,
  ValueNotifier<bool> isLoadingMore,
) async {
  final context = state.context;
  final nextPageProvider = _nextConversationPageProvider(state);
  final pageSubscription = _listenForNextConversationPage(
    state.ref,
    nextPageProvider,
    isLoadingMore,
  );
  try {
    final nextPage = await _readNextConversationPage(
      state.ref,
      nextPageProvider,
    );
    if (!context.mounted) return;
    _appendNextConversationPage(state, nextPage);
  } finally {
    pageSubscription.close();
    _stopLoadingMore(context, isLoadingMore);
  }
}

ProviderSubscription<AsyncValue<List<ConversationEntity>>>
_listenForNextConversationPage(
  WidgetRef ref,
  ConversationsStreamProvider provider,
  ValueNotifier<bool> isLoadingMore,
) => ref.listenManual(provider, (_, _) => isLoadingMore.value = true);

Future<List<ConversationEntity>> _readNextConversationPage(
  WidgetRef ref,
  ConversationsStreamProvider provider,
) => ref.read(provider.future);

ConversationsStreamProvider _nextConversationPageProvider(
  _ChatListPaginationState state,
) => conversationsStreamProvider((
  workspaceId: state.workspaceId,
  search: state.search,
  labelIds: state.labelIds,
  scope: state.scope,
  pagination: (
    limit: _conversationPageSize + 1,
    offset: state.loadedChats.value.length,
  ),
));

void _stopLoadingMore(BuildContext context, ValueNotifier<bool> isLoadingMore) {
  if (context.mounted) isLoadingMore.value = false;
}

void _appendNextConversationPage(
  _ChatListPaginationState state,
  List<ConversationEntity> nextPage,
) {
  final loadedChats = state.loadedChats;
  final existingIds = loadedChats.value.map((chat) => chat.id).toSet();
  final nextChats = _newConversationPage(nextPage, existingIds);
  loadedChats.value = [...loadedChats.value, ...nextChats];
  state.hasMore.value = nextPage.length > _conversationPageSize;
}

List<ConversationEntity> _newConversationPage(
  List<ConversationEntity> nextPage,
  Set<String> existingIds,
) => nextPage
    .take(_conversationPageSize)
    .where((chat) => !existingIds.contains(chat.id))
    .toList();
final _logger = Logger('chat_list');

class const ChatListWidget({
  required final String workspaceId,
  final ConversationListScope scope = ConversationListScope.active,
  super.key,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ChatListContent(
      state: _useChatListState(context, ref, workspaceId, scope),
    );
  }
}

_ChatListHookState _useChatListHookState(
  WidgetRef ref,
  String workspaceId,
  ConversationListScope scope,
) {
  final input = _useChatListInputState();
  final results = _useChatListResultsState();

  useEffect(() => _clearSelectedChats(results.selectedChats), [
    workspaceId,
    scope,
  ]);
  final query = _useChatListQueryState((
    ref: ref,
    workspaceId: workspaceId,
    input: input,
    scope: scope,
  ));

  return _createChatListHookState(input, results, query);
}

_ChatListHookState _createChatListHookState(
  _ChatListInputState input,
  _ChatListResultsState results,
  _ChatListQueryState query,
) => (
  input: input,
  results: results,
  normalizedSearch: query.normalizedSearch,
  debouncedSearch: query.debouncedSearch,
  chatListAsync: query.chatListAsync,
);

_ChatListInputState _useChatListInputState() => (
  searchController: useTextEditingController(),
  searchText: useState(''),
  selectedLabelIds: useState(<String>{}),
  showSearchInput: useState(false),
);

_ChatListResultsState _useChatListResultsState() => (
  loadedChats: useState<List<ConversationEntity>>([]),
  hasMore: useState(_initialHasMore),
  isLoadingMore: useState(_initialIsLoadingMore),
  selectedChats: useState(_initialSelectedChats),
  isBulkActionRunning: useState(_initialIsBulkActionRunning),
);

const _initialHasMore = false;
const _initialIsLoadingMore = false;
const _initialIsBulkActionRunning = false;
const _initialSelectedChats = <String, ConversationEntity>{};

void Function()? _clearSelectedChats(
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
) {
  selectedChats.value = {};

  return null;
}

typedef _ChatListQueryState = ({
  String normalizedSearch,
  String? debouncedSearch,
  AsyncValue<List<ConversationEntity>> chatListAsync,
});
typedef _ChatListQueryRequest = ({
  WidgetRef ref,
  String workspaceId,
  _ChatListInputState input,
  ConversationListScope scope,
});

typedef _ChatListPageRequest = ({
  String workspaceId,
  String search,
  ConversationListScope scope,
  Set<String> labelIds,
});

_ChatListQueryState _useChatListQueryState(_ChatListQueryRequest request) {
  final normalizedSearch = request.input.searchText.value.trim();
  final debouncedSearch = useDebounced(
    normalizedSearch,
    _conversationSearchDebounce,
  );
  final chatListAsync = _watchChatListPage(request, debouncedSearch ?? '');

  return (
    normalizedSearch: normalizedSearch,
    debouncedSearch: debouncedSearch,
    chatListAsync: chatListAsync,
  );
}

AsyncValue<List<ConversationEntity>> _watchChatListPage(
  _ChatListQueryRequest request,
  String search,
) => request.ref.watch(
  _chatListPageProvider(_chatListPageRequest(request, search)),
);

_ChatListPageRequest _chatListPageRequest(
  _ChatListQueryRequest request,
  String search,
) => (
  workspaceId: request.workspaceId,
  search: search,
  scope: request.scope,
  labelIds: _chatListLabelIds(request),
);

Set<String> _chatListLabelIds(_ChatListQueryRequest request) {
  final selectedLabelIds = request.input.selectedLabelIds.value;

  return selectedLabelIds.isEmpty ? const {} : selectedLabelIds;
}

ConversationsStreamProvider _chatListPageProvider(
  _ChatListPageRequest request,
) => conversationsStreamProvider((
  workspaceId: request.workspaceId,
  search: request.search,
  labelIds: request.labelIds,
  scope: request.scope,
  pagination: (limit: _conversationPageSize + 1, offset: 0),
));

_ChatListDataState _chatListDataState(_ChatListHookState hooks) {
  final chatListAsync = hooks.chatListAsync;
  final fetchedChats = chatListAsync.asData?.value;
  final search = _chatListSearchData(hooks, fetchedChats);

  return (
    databaseSearch: search.databaseSearch,
    fetchedChats: fetchedChats,
    isRefreshing: chatListAsync.isLoading,
    hasError: chatListAsync.hasError,
    isDebouncing: search.isDebouncing,
    hasSearchInput: search.hasSearchInput,
    fetchedHasMore: search.fetchedHasMore,
  );
}

typedef _ChatListSearchData = ({
  String databaseSearch,
  bool isDebouncing,
  bool hasSearchInput,
  bool fetchedHasMore,
});

_ChatListSearchData _chatListSearchData(
  _ChatListHookState hooks,
  List<ConversationEntity>? fetchedChats,
) {
  final debouncedSearch = hooks.debouncedSearch;

  return (
    databaseSearch: debouncedSearch ?? '',
    isDebouncing: _isSearchDebouncing(hooks.normalizedSearch, debouncedSearch),
    hasSearchInput: _hasChatSearchInput(hooks, fetchedChats),
    fetchedHasMore: _fetchedChatPageHasMore(fetchedChats),
  );
}

bool _hasChatSearchInput(
  _ChatListHookState hooks,
  List<ConversationEntity>? fetchedChats,
) =>
    hooks.input.showSearchInput.value ||
    hooks.input.selectedLabelIds.value.isNotEmpty ||
    fetchedChats?.isNotEmpty == true;

bool _fetchedChatPageHasMore(List<ConversationEntity>? fetchedChats) =>
    fetchedChats != null && fetchedChats.length > _conversationPageSize;

_ChatListViewState _useChatListState(
  BuildContext context,
  WidgetRef ref,
  String workspaceId,
  ConversationListScope scope,
) {
  final hooks = _useChatListHookState(ref, workspaceId, scope);
  _useChatListEffects(hooks);

  return _createChatListViewState((
    context: context,
    ref: ref,
    workspaceId: workspaceId,
    scope: scope,
    hooks: hooks,
  ));
}

void _useChatListEffects(_ChatListHookState hooks) {
  _useChatListSearchEffect(hooks);
  _useChatListFirstPageEffect(hooks);
}

void _useChatListSearchEffect(_ChatListHookState hooks) {
  final databaseSearch = hooks.debouncedSearch ?? '';
  final labelKey = hooks.input.selectedLabelIds.value.toList()..sort();
  useEffect(() => _resetSearchEffect(hooks.results), [
    databaseSearch,
    labelKey.join('\u0000'),
  ]);
}

void _useChatListFirstPageEffect(_ChatListHookState hooks) {
  final effectsState = (
    chatListAsync: hooks.chatListAsync,
    loadedChats: hooks.results.loadedChats,
    hasMore: hooks.results.hasMore,
    showSearchInput: hooks.input.showSearchInput,
  );
  useEffect(() => _updateFirstPageEffect(effectsState), [hooks.chatListAsync]);
}

_ChatListViewState _createChatListViewState(_ChatListRuntimeState runtime) {
  final hooks = runtime.hooks;
  final data = _chatListDataState(hooks);
  final visible = _chatListVisibleData(hooks.results, data);
  final actions = _chatListActions(runtime, data.databaseSearch);

  return _ChatListViewState(
    data: data,
    visible: visible,
    actions: actions,
    scope: runtime.scope,
  );
}

_ChatListVisibleData _chatListVisibleData(
  _ChatListResultsState results,
  _ChatListDataState data,
) {
  final loaded = results.loadedChats.value;

  return (
    chats: loaded.isEmpty
        ? data.fetchedChats?.take(_conversationPageSize).toList() ?? const []
        : loaded,
    hasMore: results.hasMore.value || (loaded.isEmpty && data.fetchedHasMore),
    isLoadingMore: results.isLoadingMore.value,
  );
}

_ChatListActions _chatListActions(
  _ChatListRuntimeState runtime,
  String databaseSearch,
) {
  final hooks = runtime.hooks;

  return (
    callbacks: _chatListActionCallbacks(
      hooks.input.searchText,
      _chatListPaginationState(runtime, databaseSearch),
    ),
    input: hooks.input,
    results: hooks.results,
    workspaceId: runtime.workspaceId,
  );
}

_ChatListSelectionChanged _conversationSelectionChanged(
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  ValueNotifier<bool> isBulkActionRunning,
) => (chat, {required selected}) {
  if (isBulkActionRunning.value) return;

  _setConversationSelection(selectedChats, chat, selected: selected);
};

_ChatListActionCallbacks _chatListActionCallbacks(
  ValueNotifier<String> searchText,
  _ChatListPaginationState paginationState,
) => (
  onLoadMore: () => unawaited(_loadMoreConversations(paginationState)),
  onSearchChanged: (value) => searchText.value = value,
);

void _setConversationSelection(
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  ConversationEntity chat, {
  required bool selected,
}) {
  final updated = {...selectedChats.value};
  if (selected) {
    updated[chat.id] = chat;
  } else {
    final _ = updated.remove(chat.id);
  }
  selectedChats.value = updated;
}

_ChatListPaginationState _chatListPaginationState(
  _ChatListRuntimeState runtime,
  String search,
) {
  final results = runtime.hooks.results;

  return (
    context: runtime.context,
    ref: runtime.ref,
    workspaceId: runtime.workspaceId,
    search: search,
    scope: runtime.scope,
    loadedChats: results.loadedChats,
    hasMore: results.hasMore,
    isLoadingMore: results.isLoadingMore,
    labelIds: runtime.hooks.input.selectedLabelIds.value,
  );
}

bool _isSearchDebouncing(String normalizedSearch, String? debouncedSearch) =>
    debouncedSearch == null
    ? normalizedSearch.isNotEmpty
    : debouncedSearch != normalizedSearch;

class const _ChatListContent({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) {
    final viewState = state;
    if (!viewState.showSearchInput && viewState.isRefreshing) {
      return const Center(child: AuraSpinner());
    }
    if (!viewState.showSearchInput && viewState.hasError) {
      return const Center(
        child: AuraText(
          child: TextLocale(LocaleKeys.workspace_management_unexpected_error),
        ),
      );
    }

    return _ChatListLoaded(state: viewState);
  }
}

class const _ChatListEmptyState({
  required final String workspaceId,
  required final ConversationListScope scope,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (scope) {
    .active => _ChatListActiveEmptyState(workspaceId: workspaceId),
    .archived => const _ChatListArchivedEmptyState(),
  };
}

class const _ChatListActiveEmptyState({required final String workspaceId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: AuraPadding(
      child: _ChatListEmptyStateColumn(workspaceId: workspaceId),
      padding: const .all(.xl),
    ),
  );
}

class const _ChatListArchivedEmptyState() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) => _ChatListArchivedEmptyStateScrollView(
      minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0,
    ),
  );
}

class const _ChatListArchivedEmptyStateScrollView({
  required final double minHeight,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: ConstrainedBox(
      constraints: .new(minHeight: minHeight),
      child: const _ChatListArchivedEmptyStateCenter(),
    ),
  );
}

class const _ChatListArchivedEmptyStateCenter() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Center(
    child: AuraPadding(
      child: _ChatListArchivedEmptyStateMessage(),
      padding: .all(.xl),
    ),
  );
}

class const _ChatListArchivedEmptyStateMessage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: .min,
    children: [
      AuraIcon(Icons.archive_outlined, size: .extraLarge),
      AuraSizedBox(height: .md),
      AuraText(
        child: TextLocale(
          LocaleKeys.chats_screens_archived_conversations_empty,
        ),
        style: .heading3,
        textAlign: .center,
      ),
    ],
  );
}

const _emptyStateSectionGap = AuraSizedBox(height: .md);

class const _ChatListEmptyStateColumn({required final String workspaceId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: .center,
    children: [
      const AuraIcon(Icons.chat_outlined, size: .extraLarge),
      _emptyStateSectionGap,
      const AuraText(
        child: TextLocale(
          LocaleKeys.home_screen_conversation_states_no_chats_yet,
        ),
        style: .heading3,
      ),
      const AuraSizedBox(height: .sm),
      const AuraText(
        child: TextLocale(
          LocaleKeys.home_screen_conversation_states_start_first_conversation,
        ),
        textAlign: .center,
      ),
      _emptyStateSectionGap,
      _ChatListStartButton(workspaceId: workspaceId),
    ],
  );
}

class const _ChatListStartButton({required final String workspaceId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: () => NewChatRoute(workspaceId: workspaceId).go(context),
    child: const TextLocale(LocaleKeys.home_screen_actions_start_new_chat),
  );
}

class const _ChatTile({
  required final ConversationEntity chat,
  required final String workspaceId,
  required final ConversationListScope scope,
  required final _ChatTileSelectionState selection,
  super.key,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ChatTile> createState() => _ChatTileState();
}

class _ChatTileState extends ConsumerState<_ChatTile> {
  final _menuController = AuraPopupMenuController();

  @override
  void dispose() {
    _menuController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _buildTileProvider(context);
}

extension on _ChatTileState {
  Widget _buildTileProvider(BuildContext context) => _ChatTileProvider(
    chat: widget.chat,
    workspaceId: widget.workspaceId,
    scope: widget.scope,
    isSelected: widget.selection.isSelected,
    controller: _menuController,
    callbacks: _tileCallbacks(context),
    onArchiveExport: () => unawaited(_exportConversationArchive(context)),
  );

  _ChatTileCallbacks _tileCallbacks(BuildContext context) => (
    actions: _tileActionCallbacks(context),
    onMenuToggle: _menuController.toggle,
    selection: _tileSelectionCallbacks(context),
  );

  _ChatTileActionCallbacks _tileActionCallbacks(BuildContext context) => (
    onFork: () => _handleFork(context),
    onDelete: () => _handleDelete(context),
    onArchiveStateChange: () => _setArchivedState(context),
    onTogglePin: () => _togglePin(widget.chat),
    onRename: () => _handleRename(context),
    onAssignLabels: () => _handleAssignLabels(context),
  );

  _ChatTileSelectionCallbacks _tileSelectionCallbacks(BuildContext context) => (
    onTap: _selectionAwareTap(context),
    onSelectionChanged: widget.selection.isSelectionEnabled
        ? widget.selection.onSelectionChanged
        : null,
  );

  VoidCallback? _selectionAwareTap(BuildContext context) {
    final selection = widget.selection;
    if (widget.scope == ConversationListScope.archived) {
      return () => _openConversation(context);
    }
    if (!selection.isSelectionEnabled) return null;

    return selection.isSelectionMode
        ? () => selection.onSelectionChanged(!selection.isSelected)
        : () => _openConversation(context);
  }
}

extension on _ChatTileState {
  Future<void> _handleAssignLabels(BuildContext context) async {
    final _ = await ConversationLabelDialogs.showAssignment(
      context,
      workspaceId: widget.workspaceId,
      conversation: widget.chat,
      actions: ref.read(conversationLabelActionsProvider),
    );
  }

  Future<void> _handleRename(BuildContext context) async {
    final title = await RenameConversationDialog.show(
      context,
      title: widget.chat.title,
    );
    if (title == null) return;

    await ref
        .read(
          conversationChatProvider(widget.workspaceId, widget.chat.id).notifier,
        )
        .rename(widget.chat, title);
  }

  Future<void> _handleDelete(BuildContext context) =>
      _confirmChatDelete(this, context);

  Future<void> _setArchivedState(BuildContext context) async {
    final isArchived = widget.scope == ConversationListScope.active;
    try {
      await _saveArchivedState(isArchived);
      if (!context.mounted) return;
      _showArchiveStateFeedback(context, isArchived);
    } on Object {
      if (!context.mounted) return;
      _showArchiveStateError(context);
    }
  }

  Future<void> _saveArchivedState(bool isArchived) => ref
      .read(setConversationArchivedUsecaseProvider)
      .call(
        workspaceId: widget.chat.workspaceId,
        conversationId: widget.chat.id,
        isArchived: isArchived,
      );

  void _showArchiveStateFeedback(BuildContext context, bool isArchived) {
    final content = isArchived
        ? const TextLocale(LocaleKeys.chats_screens_chat_conversation_archived)
        : const TextLocale(LocaleKeys.chats_screens_chat_conversation_restored);
    final _ = AuraSnackBars.show(context: context, content: content);
  }

  void _showArchiveStateError(BuildContext context) {
    final _ = AuraSnackBars.show(
      context: context,
      content: const TextLocale(
        LocaleKeys.chats_screens_chat_conversation_archive_state_error,
      ),
      variant: .error,
    );
  }

  Future<void> _handleFork(BuildContext context) =>
      _forkChatAndNavigate(this, context);

  Future<void> _exportConversationArchive(BuildContext context) async {
    try {
      await _previewAndExportConversationArchive(context);
    } on Object catch (error, stackTrace) {
      if (!context.mounted) return;
      _reportArchiveExportError(context, error, stackTrace);
    }
  }

  Future<void> _previewAndExportConversationArchive(
    BuildContext context,
  ) async {
    final preview = await ref
        .read(conversationArchiveUsecaseProvider)
        .previewConversation(conversationId: widget.chat.id);
    if (!context.mounted) return;

    final decision = await ConversationArchiveExportReviewDialog.show(
      context,
      fileName: 'conversation.auravibes.json',
      preview: preview,
    );
    if (!context.mounted) return;
    await _saveReviewedConversationArchive(context, decision, preview);
  }

  Future<void> _saveReviewedConversationArchive(
    BuildContext context,
    ({bool includeAttachments})? decision,
    ConversationArchiveExportPreview preview,
  ) async {
    if (decision == null || !context.mounted) return;
    final saved = await _saveConversationArchive(
      includeAttachments: decision.includeAttachments,
      expectedPreview: preview,
    );
    if (!saved || !context.mounted) return;

    ConversationArchiveFeedback.showExported(context);
  }

  Future<bool> _saveConversationArchive({
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) async {
    final fileService = ref.read(conversationArchiveFileServiceProvider);
    final usecase = ref.read(conversationArchiveUsecaseProvider);
    if (fileService.supportsStreaming) {
      return await _saveConversationArchiveStream(
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      );
    }
    final archiveJson = await usecase.exportConversation(
      conversationId: widget.chat.id,
      includeAttachments: includeAttachments,
      expectedPreview: expectedPreview,
    );

    return await fileService.saveArchiveJson(archiveJson);
  }

  Future<bool> _saveConversationArchiveStream({
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) async {
    final fileService = ref.read(conversationArchiveFileServiceProvider);
    final chunks = await ref
        .read(conversationArchiveUsecaseProvider)
        .exportConversationChunks(
          conversationId: widget.chat.id,
          includeAttachments: includeAttachments,
          expectedPreview: expectedPreview,
        );

    return await fileService.saveArchiveStream(chunks);
  }

  void _reportArchiveExportError(
    BuildContext context,
    Object error,
    StackTrace _,
  ) {
    _logger.warning('Failed to export conversation archive');
    ConversationArchiveFeedback.showError(context, error);
  }

  Future<void> _deleteChat(ConversationEntity chat) async {
    final _ = await ref
        .read(bulkConversationActionsUsecaseProvider)
        .delete(chat);
    if (!mounted) return;
    _invalidateConversations(chat.workspaceId);
  }

  Future<void> _togglePin(ConversationEntity chat) async {
    final updated = await ref
        .read(bulkConversationActionsUsecaseProvider)
        .setPinned(chat, isPinned: !chat.isPinned);
    if (!mounted || updated == null) return;
    _invalidateConversations(chat.workspaceId);
  }

  Future<String> _forkChat(ConversationEntity chat) async {
    final cloud = await ref.read(
      cloudConversationUsecaseProvider(chat.workspaceId).future,
    );
    if (cloud != null) {
      final fork = await cloud.fork(chat);
      _invalidateConversations(chat.workspaceId);

      return fork.id;
    } else {
      final fork = await ref.read(forkConversationUsecaseProvider).call(chat);
      _invalidateConversations(chat.workspaceId);

      return fork.id;
    }
  }

  void _invalidateConversations(String workspaceId) => ref.invalidate(
    conversationsStreamProvider((
      workspaceId: workspaceId,
      search: '',
      labelIds: const {},
      scope: .active,
      pagination: (limit: null, offset: 0),
    )),
  );

  void _openConversation(BuildContext context) {
    ConversationRoute(
      workspaceId: widget.workspaceId,
      chatId: widget.chat.id,
    ).go(context);
  }
}

Future<void> _forkChatAndNavigate(
  _ChatTileState state,
  BuildContext context,
) async {
  try {
    final forkId = await state._forkChat(state.widget.chat);
    if (!context.mounted) return;
    _navigateToChatFork(context, state.widget.workspaceId, forkId);
  } on Object {
    if (!context.mounted) return;
    _showChatForkError(context);
  }
}

void _navigateToChatFork(
  BuildContext context,
  String workspaceId,
  String forkId,
) {
  if (!context.mounted) return;
  ConversationRoute(workspaceId: workspaceId, chatId: forkId).go(context);
}

void _showChatForkError(BuildContext context) {
  if (!context.mounted) return;
  final _ = AuraSnackBars.show(
    context: context,
    content: const TextLocale(
      LocaleKeys.chats_screens_chat_conversation_fork_error,
    ),
    variant: .error,
  );
}

Future<void> _confirmChatDelete(
  _ChatTileState state,
  BuildContext context,
) async {
  final confirmed = await DeleteConversationConfirmDialog.show(context);
  if (!confirmed) return;
  if (!context.mounted) return;

  await _deleteChatWithErrorHandling(state, context);
}

Future<void> _deleteChatWithErrorHandling(
  _ChatTileState state,
  BuildContext context,
) async {
  try {
    await state._deleteChat(state.widget.chat);
  } on Object catch (error, stackTrace) {
    _logger.severe(
      'Failed to delete conversation ${state.widget.chat.id}',
      error,
      stackTrace,
    );
    if (!context.mounted) return;
    final _ = AuraSnackBars.show(
      context: context,
      content: TextLocale(_chatDeleteErrorKey(error)),
      variant: .error,
    );
  }
}

String _chatDeleteErrorKey(Object error) => error is CloudAppException
    ? CloudAppErrors.localizationKey(error)
    : LocaleKeys.chats_screens_chat_conversation_delete_error;

class const _ChatTileProvider({
  required final ConversationEntity chat,
  required final String workspaceId,
  required final ConversationListScope scope,
  required final bool isSelected,
  required final AuraPopupMenuController controller,
  required final _ChatTileCallbacks callbacks,
  required final VoidCallback onArchiveExport,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => _buildTile(ref);
}

extension on _ChatTileProvider {
  Widget _buildTile(WidgetRef ref) {
    final modelDisplayName = _chatModelDisplayName(ref, workspaceId, chat);
    final title = ref.watch(streamingTitleProvider(chat.id)) ?? chat.title;
    final showBackupAction = _shouldShowBackupAction(ref, workspaceId);

    return _buildView(modelDisplayName, title, showBackupAction);
  }

  Widget _buildView(
    String? modelDisplayName,
    String title,
    bool showBackupAction,
  ) => _ChatTileView(
    chat: chat,
    scope: scope,
    isSelected: isSelected,
    modelDisplayName: modelDisplayName,
    title: title,
    controller: controller,
    callbacks: callbacks,
    onArchiveExport: showBackupAction ? onArchiveExport : null,
  );
}

String? _chatModelDisplayName(
  WidgetRef ref,
  String workspaceId,
  ConversationEntity chat,
) => ref
    .watch(listWorkspaceModelSelectionsProvider(workspaceId: workspaceId))
    .asData
    ?.value
    .where((cm) => cm.workspaceModelSelection.id == chat.modelId)
    .firstOrNull
    ?.workspaceModelSelection
    .modelId;

bool _shouldShowBackupAction(WidgetRef ref, String workspaceId) =>
    switch (ref.watch(workspaceSessionForRouteProvider(workspaceId))) {
      AsyncData(value: final session) => session.cloud == null,
      AsyncLoading() || AsyncError() => false,
    };

class const _ChatListLoaded({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) {
    final viewState = state;
    if (!viewState.showSearchInput) {
      return _ChatListNoSearchState(state: viewState);
    }

    return _ChatListLoadedBody(state: viewState);
  }
}

class const _ChatListNoSearchState({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Column(
    children: [
      _ChatListLabelToolbar(state: state),
      Expanded(
        child: _ChatListEmptyState(
          workspaceId: state.workspaceId,
          scope: state.scope,
        ),
      ),
    ],
  );
}

class const _ChatListLabelToolbar({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => ConversationLabelsToolbar(
    workspaceId: state.workspaceId,
    selectedLabelIds: state.selectedLabelIds.value,
    onSelectedLabelIdsChanged: (labelIds) {
      state.selectedLabelIds.value = labelIds;
    },
  );
}

class const _ChatListLoadedBody({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Column(
    children: [
      _ChatListLoadedHeader(state: state),
      Expanded(child: _ChatListResults(state: state)),
      _ChatListLoadMoreArea(state: state),
    ],
  );
}

class const _ChatListLoadedHeader({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Column(
    mainAxisSize: .min,
    children: [
      if (state.scope == ConversationListScope.active)
        _ChatListBulkActions(
          workspaceId: state.workspaceId,
          selectedChats: state.selectedChats,
          isBulkActionRunning: state.isBulkActionRunning,
        ),
      _ChatListLabelToolbar(state: state),
      _ChatListSearchInput(state: state),
    ],
  );
}

class const _ChatListLoadMoreArea({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) =>
      state.hasMore && !state.isRefreshing && !state.hasError
      ? _ChatListLoadMore(state: state)
      : const SizedBox.shrink();
}

class const _ChatListBulkActions({
  required final String workspaceId,
  required final ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  required final ValueNotifier<bool> isBulkActionRunning,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ChatListBulkActions> createState() =>
      _ChatListBulkActionsState();
}

class _ChatListBulkActionsState extends ConsumerState<_ChatListBulkActions> {
  bool _isWorking = false;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, ConversationEntity>>(
        valueListenable: widget.selectedChats,
        builder: (context, selected, _) => selected.isEmpty
            ? const SizedBox.shrink()
            : _buildActionBar(selected),
      );

  Widget _buildActionBar(Map<String, ConversationEntity> selected) =>
      _ChatListBulkActionBar(
        selected: selected,
        isWorking: _isWorking,
        canExportArchive: _shouldShowBackupAction(ref, widget.workspaceId),
        callbacks: _bulkActionCallbacks(selected),
      );

  _ChatListBulkActionCallbacks _bulkActionCallbacks(
    Map<String, ConversationEntity> selected,
  ) => (
    onPin: (isPinned) =>
        unawaited(_setPins(selected.values.toList(), isPinned)),
    onDelete: () => unawaited(_deleteSelected()),
    onArchiveExport: () => unawaited(_exportSelected(selected.values)),
    onClear: _clearSelected,
  );

  void _setWorking(bool isWorking) => setState(() => _isWorking = isWorking);
}

extension on _ChatListBulkActionsState {
  void _clearSelected() {
    if (_isWorking) return;
    widget.selectedChats.value = {};
  }

  Future<void> _exportSelected(Iterable<ConversationEntity> selected) async {
    if (_isWorking) return;
    final selectedConversations = selected.toList(growable: false);
    try {
      await _previewAndReviewSelectedArchive(selectedConversations);
    } on Object catch (error, stackTrace) {
      _reportSelectedArchiveError(error, stackTrace);
    }
  }

  Future<void> _previewAndReviewSelectedArchive(
    List<ConversationEntity> selected,
  ) async {
    final preview = await _previewSelectedArchive(selected);
    if (!mounted) return;

    final decision = await _reviewSelectedArchive(preview);
    await _exportReviewedSelection(selected, decision, preview);
  }

  Future<ConversationArchiveExportPreview> _previewSelectedArchive(
    List<ConversationEntity> selected,
  ) => ref
      .read(conversationArchiveUsecaseProvider)
      .previewConversations(
        workspaceId: widget.workspaceId,
        conversationIds: [for (final conversation in selected) conversation.id],
      );

  Future<({bool includeAttachments})?> _reviewSelectedArchive(
    ConversationArchiveExportPreview preview,
  ) => ConversationArchiveExportReviewDialog.show(
    context,
    fileName: 'conversations.auravibes.json',
    preview: preview,
  );

  Future<void> _exportReviewedSelection(
    List<ConversationEntity> selected,
    ({bool includeAttachments})? decision,
    ConversationArchiveExportPreview preview,
  ) async {
    if (decision == null || !mounted) return;

    await _withWorking(
      () => _exportSelectedArchive(
        selected,
        includeAttachments: decision.includeAttachments,
        expectedPreview: preview,
      ),
    );
  }

  Future<void> _exportSelectedArchive(
    Iterable<ConversationEntity> selected, {
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) async {
    try {
      final saved = await _createAndSaveSelectedArchive(
        selected,
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      );
      if (!saved || !mounted) return;
      ConversationArchiveFeedback.showExported(context);
    } on Object catch (error, stackTrace) {
      _reportSelectedArchiveError(error, stackTrace);
    }
  }

  Future<bool> _createAndSaveSelectedArchive(
    Iterable<ConversationEntity> selected, {
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) async {
    final fileService = ref.read(conversationArchiveFileServiceProvider);
    if (fileService.supportsStreaming) {
      final chunks = await _createSelectedArchiveChunks(
        selected,
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      );

      return await fileService.saveArchiveStream(
        chunks,
        fileName: 'conversations.auravibes.json',
      );
    }

    return await _saveSelectedArchive(
      await _createSelectedArchive(
        selected,
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      ),
    );
  }

  Future<Iterable<Uint8List>> _createSelectedArchiveChunks(
    Iterable<ConversationEntity> selected, {
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) => ref
      .read(conversationArchiveUsecaseProvider)
      .exportConversationsChunks(
        workspaceId: widget.workspaceId,
        conversationIds: [for (final chat in selected) chat.id],
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      );

  Future<String> _createSelectedArchive(
    Iterable<ConversationEntity> selected, {
    required bool includeAttachments,
    required ConversationArchiveExportPreview expectedPreview,
  }) => ref
      .read(conversationArchiveUsecaseProvider)
      .exportConversations(
        workspaceId: widget.workspaceId,
        conversationIds: [for (final chat in selected) chat.id],
        includeAttachments: includeAttachments,
        expectedPreview: expectedPreview,
      );

  Future<bool> _saveSelectedArchive(String archiveJson) => ref
      .read(conversationArchiveFileServiceProvider)
      .saveArchiveJson(archiveJson, fileName: 'conversations.auravibes.json');

  void _reportSelectedArchiveError(Object error, StackTrace _) {
    _logger.warning('Failed to export conversation archive');
    if (!mounted) return;
    ConversationArchiveFeedback.showError(context, error);
  }

  Future<void> _setPins(List<ConversationEntity> chats, bool isPinned) async {
    if (_isWorking) return;
    await _withWorking(() => _applyPins(chats, isPinned));
  }

  Future<void> _applyPins(List<ConversationEntity> chats, bool isPinned) async {
    final result = await ref
        .read(bulkConversationActionsUsecaseProvider)
        .pinMany(chats, isPinned: isPinned);
    if (!mounted) return;

    _recordPinnedChats(widget.selectedChats, result.updated);
    _finishBulkAction(
      LocaleKeys.chats_screens_chats_list_bulk_pin_failures,
      result.failures,
      result.errors,
      action: 'pin',
    );
  }

  Future<void> _deleteSelected() async {
    if (_isWorking) return;
    final confirmed = await DeleteConversationConfirmDialog.show(
      context,
      bulk: true,
    );
    if (!confirmed || !mounted) return;
    final chats = widget.selectedChats.value.values.toList();
    if (chats.isEmpty) return;
    await _withWorking(() => _deleteChats(chats));
  }

  Future<void> _deleteChats(List<ConversationEntity> chats) async {
    final result = await ref
        .read(bulkConversationActionsUsecaseProvider)
        .deleteMany(chats);
    if (!mounted) return;

    _recordDeletedChats(widget.selectedChats, result.deleted);
    _finishBulkAction(
      LocaleKeys.chats_screens_chats_list_bulk_delete_failures,
      result.failures,
      result.errors,
      action: 'delete',
    );
  }

  Future<void> _withWorking(Future<void> Function() action) async {
    _setWorking(true);
    widget.isBulkActionRunning.value = true;
    try {
      await action();
    } finally {
      if (mounted) {
        _setWorking(false);
        widget.isBulkActionRunning.value = false;
      }
    }
  }

  void _finishBulkAction(
    String key,
    List<ConversationEntity> failures,
    List<BulkConversationOperationError> errors, {
    required String action,
  }) {
    if (!mounted) return;
    for (final failure in errors) {
      _logger.severe(
        'Failed to $action conversation ${failure.conversation.id}',
        failure.error,
        failure.stackTrace,
      );
    }
    ref.invalidate(
      conversationsStreamProvider((
        workspaceId: widget.workspaceId,
        search: '',
        labelIds: const {},
        scope: .active,
        pagination: (limit: null, offset: 0),
      )),
    );
    _showConversationFailures(context, key, failures);
  }
}

void _recordPinnedChats(
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  List<ConversationEntity> chats,
) {
  final updated = {...selectedChats.value};
  for (final chat in chats) {
    if (updated.containsKey(chat.id)) updated[chat.id] = chat;
  }
  selectedChats.value = updated;
}

void _recordDeletedChats(
  ValueNotifier<Map<String, ConversationEntity>> selectedChats,
  List<ConversationEntity> chats,
) {
  final updated = {...selectedChats.value};
  for (final chat in chats) {
    final _ = updated.remove(chat.id);
  }
  selectedChats.value = updated;
}

bool _shouldPinSelected(Map<String, ConversationEntity> selected) =>
    !selected.values.every((chat) => chat.isPinned);

void _showConversationFailures(
  BuildContext context,
  String key,
  List<ConversationEntity> failures,
) {
  if (failures.isEmpty || !context.mounted) return;
  final titles = failures.map((chat) => chat.title).join(', ');
  final _ = AuraSnackBars.show(
    context: context,
    content: TextLocale(key, args: [titles]),
    variant: .error,
  );
}

typedef _ChatListBulkActionCallbacks = ({
  ValueChanged<bool> onPin,
  VoidCallback onDelete,
  VoidCallback onArchiveExport,
  VoidCallback onClear,
});

class const _ChatListBulkActionBar({
  required final Map<String, ConversationEntity> selected,
  required final bool isWorking,
  required final bool canExportArchive,
  required final _ChatListBulkActionCallbacks callbacks,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const AuraEdgeInsetsGeometry.only(
      left: .md,
      top: .sm,
      right: .md,
    ).toEdgeInsets(context),
    child: _ChatListBulkActionLayout(
      count: selected.length,
      shouldPin: _shouldPinSelected(selected),
      isWorking: isWorking,
      canExportArchive: canExportArchive,
      callbacks: callbacks,
    ),
  );
}

class const _ChatListBulkActionLayout({
  required final int count,
  required final bool shouldPin,
  required final bool isWorking,
  required final bool canExportArchive,
  required final _ChatListBulkActionCallbacks callbacks,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.auraTheme.fromSpacing(.sm);

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: .center,
      children: [
        _ChatListSelectionActions(
          count: count,
          shouldPin: shouldPin,
          isWorking: isWorking,
          canExportArchive: canExportArchive,
          callbacks: callbacks,
        ),
        _ChatListManagementActions(isWorking: isWorking, callbacks: callbacks),
      ],
    );
  }
}

class const _ChatListSelectionActions({
  required final int count,
  required final bool shouldPin,
  required final bool isWorking,
  required final bool canExportArchive,
  required final _ChatListBulkActionCallbacks callbacks,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.auraTheme.fromSpacing(.sm);

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: .center,
      children: [
        _ChatListSelectedCount(count: count),
        _ChatListBulkPinButton(
          shouldPin: shouldPin,
          isWorking: isWorking,
          onPin: callbacks.onPin,
        ),
        if (canExportArchive)
          _ChatListBulkArchiveExportButton(
            isWorking: isWorking,
            onExport: callbacks.onArchiveExport,
          ),
      ],
    );
  }
}

class const _ChatListBulkArchiveExportButton({
  required final bool isWorking,
  required final VoidCallback onExport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => AuraButton(
    onPressed: onExport,
    child: const TextLocale(
      LocaleKeys.chats_screens_chats_list_bulk_archive_export,
    ),
    size: .small,
    isLoading: isWorking,
  );
}

class const _ChatListManagementActions({
  required final bool isWorking,
  required final _ChatListBulkActionCallbacks callbacks,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.auraTheme.fromSpacing(.sm);

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: .center,
      children: [
        _ChatListBulkDeleteButton(
          isWorking: isWorking,
          onDelete: callbacks.onDelete,
        ),
        _ChatListBulkClearButton(
          isWorking: isWorking,
          onClear: callbacks.onClear,
        ),
      ],
    );
  }
}

class const _ChatListSelectedCount({required final int count})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraText(
    child: Text(
      context.plural(LocaleKeys.chats_screens_chats_list_selected_count, count),
    ),
    style: .bodySmall,
  );
}

class const _ChatListBulkPinButton({
  required final bool shouldPin,
  required final bool isWorking,
  required final ValueChanged<bool> onPin,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => AuraButton(
    onPressed: () => onPin(shouldPin),
    child: TextLocale(
      shouldPin
          ? LocaleKeys.chats_screens_chats_list_bulk_pin
          : LocaleKeys.chats_screens_chats_list_bulk_unpin,
    ),
    size: .small,
    isLoading: isWorking,
  );
}

class const _ChatListBulkDeleteButton({
  required final bool isWorking,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => AuraButton(
    onPressed: onDelete,
    child: const TextLocale(LocaleKeys.chats_screens_chats_list_bulk_delete),
    size: .small,
    isLoading: isWorking,
  );
}

class const _ChatListBulkClearButton({
  required final bool isWorking,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => AuraIconButton(
    icon: Icons.close,
    onPressed: isWorking ? null : onClear,
    size: .small,
    tooltip: LocaleKeys.chats_screens_chats_list_clear_selection.tr(),
  );
}

class _ChatListSearchInput extends StatelessWidget {
  new({required _ChatListViewState state})
    : _input = AuraInput(
        controller: state.searchController,
        placeholder: const TextLocale(
          LocaleKeys.chats_screens_chats_list_search_placeholder,
        ),
        prefixIcon: const AuraIcon(Icons.search),
        suffixIcon: _ChatListSearchStatus(isSearching: state.isSearching),
        size: .small,
        textInputAction: .search,
        onChanged: state.onSearchChanged,
      );

  final AuraInput _input;

  @override
  Widget build(BuildContext _) => AuraPadding(
    child: _input,
    padding: const .only(left: .md, top: .md, right: .md),
  );
}

class const _ChatListSearchStatus({required final bool isSearching})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => SizedBox(
    width: _conversationSearchStatusSize,
    height: _conversationSearchStatusSize,
    child: AuraAnimatedContent(
      child: isSearching
          ? const AuraSpinner(
              key: ValueKey('conversation-searching'),
              size: .small,
            )
          : const SizedBox(key: ValueKey('conversation-idle')),
    ),
  );
}

class const _ChatListResults({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) {
    final viewState = state;
    if (viewState.isRefreshing) {
      return const Center(child: AuraSpinner());
    }
    if (viewState.hasError) {
      return const Center(
        child: AuraText(
          child: TextLocale(LocaleKeys.workspace_management_unexpected_error),
        ),
      );
    }
    if (viewState.chats.isEmpty) {
      return _ChatListEmptyResults(state: viewState);
    }

    return _ChatListConversationList(state: viewState);
  }
}

class const _ChatListEmptyResults({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) {
    if (state.searchQuery.trim().isNotEmpty) {
      return const _ChatListSearchEmptyState();
    }
    if (state.selectedLabelIds.value.isNotEmpty) {
      return const _ChatListNoLabelMatchesState();
    }

    return _ChatListEmptyState(
      workspaceId: state.workspaceId,
      scope: state.scope,
    );
  }
}

class const _ChatListNoLabelMatchesState() extends StatelessWidget {
  @override
  Widget build(BuildContext _) => const Center(
    child: AuraPadding(
      child: AuraText(
        child: TextLocale(
          LocaleKeys.chats_screens_conversation_labels_no_matches,
        ),
        textAlign: .center,
      ),
      padding: .all(.xl),
    ),
  );
}

class const _ChatListConversationList({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => ListView.separated(
    padding: const EdgeInsets.all(16),
    itemBuilder: _buildTile,
    separatorBuilder: (context, index) => const SizedBox(height: 10),
    itemCount: state.chats.length,
    keyboardDismissBehavior: .onDrag,
  );

  Widget _buildTile(BuildContext _, int index) =>
      _ChatListConversationListTile(state: state, index: index);
}

class const _ChatListConversationListTile({
  required final _ChatListViewState state,
  required final int index,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => ValueListenableBuilder<bool>(
    valueListenable: state.isBulkActionRunning,
    builder: _buildWithBulkActionState,
  );

  Widget _buildWithBulkActionState(
    BuildContext _,
    bool isBulkActionRunning,
    Widget? _,
  ) => ValueListenableBuilder<Map<String, ConversationEntity>>(
    valueListenable: state.selectedChats,
    builder: (context, selected, _) =>
        _buildChatTile(context, selected, isBulkActionRunning),
  );

  Widget _buildChatTile(
    BuildContext _,
    Map<String, ConversationEntity> selected,
    bool isBulkActionRunning,
  ) {
    final chat = state.chats[index];

    return _ChatTile(
      chat: chat,
      workspaceId: state.workspaceId,
      scope: state.scope,
      selection: _tileSelection(chat, selected, isBulkActionRunning),
      key: ValueKey(chat.id),
    );
  }

  _ChatTileSelectionState _tileSelection(
    ConversationEntity chat,
    Map<String, ConversationEntity> selected,
    bool isBulkActionRunning,
  ) => (
    isSelected: selected.containsKey(chat.id),
    isSelectionMode: selected.isNotEmpty,
    isSelectionEnabled:
        state.scope == ConversationListScope.active && !isBulkActionRunning,
    onSelectionChanged: (isSelected) =>
        state.onSelectionChanged(chat, selected: isSelected),
  );
}

class const _ChatListLoadMore({required final _ChatListViewState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext _) => AuraPadding(
    child: AuraButton(
      onPressed: state.onLoadMore,
      child: const TextLocale(LocaleKeys.common_show_more),
      size: .small,
      isLoading: state.isLoadingMore,
    ),
    padding: const .only(bottom: .md),
  );
}

class const _ChatListSearchEmptyState() extends StatelessWidget {
  @override
  Widget build(BuildContext _) => const Center(
    child: AuraPadding(
      child: Column(
        mainAxisSize: .min,
        children: [
          AuraIcon(Icons.search_off, size: .extraLarge),
          AuraSizedBox(height: .sm),
          AuraText(
            child: TextLocale(
              LocaleKeys.chats_screens_chats_list_search_no_results,
            ),
            textAlign: .center,
          ),
        ],
      ),
      padding: .all(.xl),
    ),
  );
}

class const _ChatTileView({
  required final ConversationEntity chat,
  required final ConversationListScope scope,
  required final bool isSelected,
  required final String? modelDisplayName,
  required final String title,
  required final AuraPopupMenuController controller,
  required final _ChatTileCallbacks callbacks,
  required final VoidCallback? onArchiveExport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraCard(
    child: _ChatTileRow(
      chat: chat,
      scope: scope,
      isSelected: isSelected,
      modelDisplayName: modelDisplayName,
      title: title,
      controller: controller,
      callbacks: callbacks,
      onArchiveExport: onArchiveExport,
    ),
    onTap: callbacks.selection.onTap,
    style: .border,
  );
}

class const _ChatTileRow({
  required final ConversationEntity chat,
  required final ConversationListScope scope,
  required final bool isSelected,
  required final String? modelDisplayName,
  required final String title,
  required final AuraPopupMenuController controller,
  required final _ChatTileCallbacks callbacks,
  required final VoidCallback? onArchiveExport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Row(
    crossAxisAlignment: .start,
    children: [
      _ChatTileMainSection(
        chat: chat,
        scope: scope,
        isSelected: isSelected,
        title: title,
        onSelectionChanged: callbacks.selection.onSelectionChanged,
      ),
      _ChatTileModelBadge(displayName: modelDisplayName),
      _ChatTileMenu(
        chat: chat,
        scope: scope,
        controller: controller,
        callbacks: callbacks,
        onArchiveExport: onArchiveExport,
      ),
    ],
  );
}

class const _ChatTileMainSection({
  required final ConversationEntity chat,
  required final ConversationListScope scope,
  required final bool isSelected,
  required final String title,
  required final ValueChanged<bool>? onSelectionChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => Expanded(
    child: Row(
      crossAxisAlignment: .start,
      children: [
        if (scope == ConversationListScope.active) ...[
          _ChatTileSelectionControl(
            conversationId: chat.id,
            isSelected: isSelected,
            title: title,
            onChanged: onSelectionChanged,
          ),
          const AuraSizedBox(width: .sm),
        ],
        Expanded(
          child: _ChatTileInfo(chat: chat, title: title),
        ),
      ],
    ),
  );
}

class const _ChatTileSelectionControl({
  required final String conversationId,
  required final bool isSelected,
  required final String title,
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraCheckbox(
    value: isSelected,
    onChanged: onChanged,
    key: ValueKey('conversation-selection-$conversationId'),
    semanticLabel:
        (isSelected
                ? LocaleKeys.chats_screens_chats_list_deselect_conversation
                : LocaleKeys.chats_screens_chats_list_select_conversation)
            .tr(args: [title]),
  );
}

class const _ChatTileModelBadge({required final String? displayName})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final displayName = this.displayName;
    if (displayName == null) return const AuraSizedBox(width: .sm);

    return Row(
      mainAxisSize: .min,
      children: [
        const AuraSizedBox(width: .sm),
        AuraBadge.text(child: Text(displayName), variant: .info),
        const AuraSizedBox(width: .sm),
      ],
    );
  }
}

class const _ChatTileInfo({
  required final ConversationEntity chat,
  required final String title,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _ChatTileTitleRow(chat: chat, title: title),
      const AuraSizedBox(height: .xs),
      _ChatTileMetadata(chat: chat, title: title),
      if (chat.labels.isNotEmpty) ...[
        const SizedBox(height: 6),
        ConversationLabelBadges(labels: chat.labels),
      ],
    ],
    crossAxisAlignment: .start,
  );
}

class const _ChatTileMetadata({
  required final ConversationEntity chat,
  required final String title,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraRow(
    children: [
      Expanded(child: _ChatTileUpdatedAt(updatedAt: chat.updatedAt)),
      ActiveSubAgentStatusWidget(
        workspaceId: chat.workspaceId,
        conversationId: chat.id,
        conversationTitle: title,
        controlKey: ValueKey('chat_list_active_sub_agents_${chat.id}'),
      ),
    ],
  );
}

class const _ChatTileUpdatedAt({required final DateTime updatedAt})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraText(
    child: Text(
      RelativeTimeFormatter.format(
        updatedAt,
        locale: Localizations.localeOf(context),
      ),
      overflow: .ellipsis,
    ),
    style: .bodySmall,
  );
}

class const _ChatTileTitleRow({
  required final ConversationEntity chat,
  required final String title,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraRow(
    children: [
      if (chat.isPinned) ...[
        const AuraIcon(Icons.push_pin_outlined, size: .small, tint: .warning),
        const AuraSizedBox(width: .sm),
      ],
      Expanded(
        child: AuraText(
          child: Text(title, overflow: .ellipsis),
          style: .heading6,
        ),
      ),
      _ChatTileDraftMarker(chat: chat),
    ],
  );
}

class const _ChatTileDraftMarker({required final ConversationEntity chat})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      conversationDraftProvider(chat.workspaceId, chat.id),
    );
    if (draft == null || draft.isEmpty) return const SizedBox.shrink();

    return AuraRow(
      children: [
        const AuraSizedBox(width: .sm),
        ConversationDraftBadge(conversationId: chat.id),
      ],
    );
  }
}

class const _ChatTileMenu({
  required final ConversationEntity chat,
  required final ConversationListScope scope,
  required final AuraPopupMenuController controller,
  required final _ChatTileCallbacks callbacks,
  required final VoidCallback? onArchiveExport,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _buildMenu();
}

extension on _ChatTileMenu {
  Widget _buildMenu() => AuraPopupMenu(
    child: AuraIconButton(
      icon: Icons.more_vert,
      onPressed: callbacks.onMenuToggle,
      size: .small,
      tooltip: LocaleKeys.chats_screens_chat_conversation_options_tooltip.tr(),
    ),
    items: _menuItems(),
    controller: controller,
  );

  List<AuraPopupMenuItem> _menuItems() {
    final actions = callbacks.actions;

    return [
      _chatTilePinItem(chat, actions.onTogglePin),
      ..._chatTileConversationItems(callbacks),
      _chatTileArchiveStateItem(scope, actions.onArchiveStateChange),
      if (onArchiveExport case final onArchiveExport?)
        _chatTileBackupItem(onArchiveExport),
      ..._chatTileMenuItems(
        onRename: actions.onRename,
        onDelete: actions.onDelete,
      ),
    ];
  }
}

List<AuraPopupMenuItem> _chatTileConversationItems(
  _ChatTileCallbacks callbacks,
) => [
  AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.chats_screens_chat_conversation_fork),
    onTap: callbacks.actions.onFork,
    leading: const AuraIcon(Icons.call_split_outlined),
  ),
  AuraPopupMenuItem(
    title: const TextLocale(
      LocaleKeys.chats_screens_conversation_labels_assignment_title,
    ),
    onTap: callbacks.actions.onAssignLabels,
    leading: const AuraIcon(Icons.label_outline),
  ),
];

AuraPopupMenuItem _chatTilePinItem(
  ConversationEntity chat,
  VoidCallback onTogglePin,
) => AuraPopupMenuItem(
  title: TextLocale(
    chat.isPinned
        ? LocaleKeys.chats_screens_chat_conversation_unpin
        : LocaleKeys.chats_screens_chat_conversation_pin,
  ),
  onTap: onTogglePin,
  leading: AuraIcon(chat.isPinned ? Icons.push_pin : Icons.push_pin_outlined),
);

AuraPopupMenuItem _chatTileArchiveStateItem(
  ConversationListScope scope,
  VoidCallback onArchiveStateChange,
) => switch (scope) {
  .active => AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.chats_screens_chat_conversation_archive),
    onTap: onArchiveStateChange,
    leading: const AuraIcon(Icons.archive_outlined),
  ),
  .archived => AuraPopupMenuItem(
    title: const TextLocale(LocaleKeys.chats_screens_chat_conversation_restore),
    onTap: onArchiveStateChange,
    leading: const AuraIcon(Icons.unarchive_outlined),
  ),
};

AuraPopupMenuItem _chatTileBackupItem(VoidCallback onArchiveExport) =>
    AuraPopupMenuItem(
      title: const TextLocale(
        LocaleKeys.chats_screens_chat_conversation_archive_export,
      ),
      onTap: onArchiveExport,
      leading: const AuraIcon(Icons.save_alt_outlined),
    );

List<AuraPopupMenuItem> _chatTileMenuItems({
  required VoidCallback onRename,
  required VoidCallback onDelete,
}) => [_chatTileRenameItem(onRename), _chatTileDeleteItem(onDelete)];

AuraPopupMenuItem _chatTileRenameItem(VoidCallback onRename) =>
    AuraPopupMenuItem(
      title: const TextLocale(
        LocaleKeys.chats_screens_chat_conversation_rename,
      ),
      onTap: onRename,
      leading: const AuraIcon(Icons.edit_outlined),
    );

AuraPopupMenuItem _chatTileDeleteItem(VoidCallback onDelete) =>
    AuraPopupMenuItem(
      title: const TextLocale(LocaleKeys.common_delete),
      onTap: onDelete,
      leading: const AuraIcon(Icons.delete_outline),
      variant: .error,
    );
