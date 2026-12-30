import 'package:auravibes_app/features/chats/models/conversation_list_scope.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_ref.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_app_exception.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_state_gateway.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';

typedef _CloudConversationPageRequest = ({
  CloudWorkspaceStateGateway gateway,
  CloudWorkspaceRef cloud,
  String? cursor,
  int? offset,
  String search,
  Set<String> labelIds,
});

class FilteredCloudConversationPageReader(
  final CloudWorkspaceStateGateway _gateway,
  final CloudWorkspaceRef _cloud,
  final ConversationListScope _scope,
  final ({int? limit, int offset}) _pagination,
  final String _search,
  final Set<String> _archivedIds, {
  final Set<String> labelIds = const {},
}) {
  final _conversations = <ConversationSummary>[];
  final _seenCursors = <String>{};
  final _seenArchivedIds = <String>{};
  int _skipped = 0;
  String? _cursor;

  bool get _stopAfterFirstPage =>
      _scope == ConversationListScope.active &&
      _pagination.limit == null &&
      _pagination.offset == 0;

  static Future<List<ConversationSummary>> readAllPages(
    CloudWorkspaceStateGateway gateway,
    CloudWorkspaceRef cloud,
  ) async {
    final conversations = <ConversationSummary>[];
    final seenCursors = <String>{};
    String? cursor;

    while (true) {
      final page = await _readCloudConversationPageAtCursor(
        _allPagesRequest(gateway, cloud, cursor),
      );
      conversations.addAll(page.conversations);

      cursor = _nextCloudConversationCursor(page.nextCursor, seenCursors);
      if (cursor == null) return conversations;
    }
  }

  Future<List<ConversationSummary>> read() async {
    if (_scope == .archived && _archivedIds.isEmpty) return [];
    if (_pagination.limit == 0) return [];
    // Server offsets match the list only without local archive filtering.
    if (_archivedIds.isEmpty && _pagination.offset > 0) {
      _skipped = _pagination.offset;
    }

    while (true) {
      if (!await _readNextPage()) return _conversations;
    }
  }

  Future<bool> _readNextPage() async {
    final page = await _readCloudConversationPageAtCursor(
      _filteredPageRequest(),
    );
    final reachedLimit = _appendMatchingConversations(page.conversations);
    final nextCursor = _nextCloudConversationCursor(
      page.nextCursor,
      _seenCursors,
    );
    if (_shouldStopAfterPage(reachedLimit, nextCursor)) return false;
    _cursor = nextCursor;

    return true;
  }

  bool _shouldStopAfterPage(bool reachedLimit, String? nextCursor) =>
      reachedLimit ||
      _stopAfterFirstPage ||
      nextCursor == null ||
      (_scope == .archived && _seenArchivedIds.length == _archivedIds.length);

  bool _appendMatchingConversations(List<ConversationSummary> page) {
    for (final conversation in page) {
      if (!_recordScopeMatch(conversation.id)) continue;
      if (_skipped < _pagination.offset) {
        _skipped++;
        continue;
      }
      _conversations.add(conversation);
      final limit = _pagination.limit;
      if (limit != null && _conversations.length >= limit) return true;
    }

    return false;
  }

  bool _recordScopeMatch(String id) {
    final isArchived = _archivedIds.contains(id);
    if (isArchived != (_scope == .archived)) return false;
    if (isArchived) {
      final _ = _seenArchivedIds.add(id);
    }

    return true;
  }

  _CloudConversationPageRequest _filteredPageRequest() => (
    gateway: _gateway,
    cloud: _cloud,
    cursor: _cursor,
    offset: _cursor == null && _skipped > 0 ? _skipped : null,
    search: _search,
    labelIds: labelIds,
  );
}

Future<ConversationPage> _readCloudConversationPageAtCursor(
  _CloudConversationPageRequest request,
) {
  return request.gateway.client.conversation.listPage(
    .new(
      workspaceId: request.cloud.cloudWorkspaceId,
      limit: 100,
      cursor: request.cursor,
      offset: request.offset,
      search: request.search.isEmpty ? null : request.search,
      labelIds: request.labelIds.toList(),
    ),
  );
}

_CloudConversationPageRequest _allPagesRequest(
  CloudWorkspaceStateGateway gateway,
  CloudWorkspaceRef cloud,
  String? cursor,
) {
  return (
    gateway: gateway,
    cloud: cloud,
    cursor: cursor,
    offset: null,
    search: '',
    labelIds: const {},
  );
}

String? _nextCloudConversationCursor(
  String? nextCursor,
  Set<String> seenCursors,
) {
  if (nextCursor == null) return null;
  if (nextCursor.isEmpty || !seenCursors.add(nextCursor)) {
    _throwInvalidCloudConversationCursor();
  }

  return nextCursor;
}

Never _throwInvalidCloudConversationCursor() {
  throw const CloudAppException(
    localizationKey: LocaleKeys.cloud_errors_malformed_resource,
    context: .conversation,
    code: 'invalidCursor',
  );
}
