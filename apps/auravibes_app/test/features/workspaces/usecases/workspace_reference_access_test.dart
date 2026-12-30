import 'dart:convert';

import 'package:auravibes_app/data/repositories/cloud_workspace_table_repository.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table_constraints.dart';
import 'package:auravibes_app/features/workspaces/services/cloud_workspace_resource_store.dart';
import 'package:auravibes_app/features/workspaces/usecases/organize_workspace_tables_usecase.dart';
import 'package:auravibes_app/features/workspaces/usecases/preview_workspace_column_usecase.dart';
import 'package:auravibes_app/features/workspaces/usecases/workspace_conversation_command_usecase.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    show WorkspaceContextSelection;
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cloud item lookup stops after the matching page', () async {
    final now = DateTime.utc(2026);
    var reads = 0;
    final store = CloudWorkspaceResourceStore.forTesting(
      watch: (_) => const Stream.empty(),
      patch: ({required requestId, required operations}) =>
          throw StateError('Unexpected patch'),
      putSecret: (_) => throw StateError('Unexpected credential operation'),
      mutateCredential: (_) =>
          throw StateError('Unexpected credential operation'),
      read: ({required pages, required eventLimit, afterSequence}) async {
        reads++;
        if (pages.single.afterResourceId != null) {
          throw StateError('Read beyond matching page');
        }
        final kind = pages.single.resourceKind;

        return ReadWorkspaceStateResponse(
          pages: [
            WorkspaceResourcePage(
              resourceKind: kind,
              resources: [
                WorkspaceResource(
                  workspaceId: 1,
                  resourceKind: kind,
                  resourceId: kind == .table ? 'table' : 'record',
                  data: jsonEncode(
                    kind == .table
                        ? {
                            'name': 'Table',
                            'labelColumnId': 'label',
                            'schemaRevision': 1,
                            'columns': [
                              {'id': 'label', 'name': 'Name', 'type': 'text'},
                            ],
                          }
                        : {
                            'tableId': 'table',
                            'schemaRevision': 1,
                            'values': {'label': 'Value'},
                          },
                  ),
                  revision: 1,
                  createdAt: now,
                  updatedAt: now,
                ),
              ],
              nextResourceId: 'more',
            ),
          ],
          currentSequence: 1,
          events: [],
          requiresSnapshot: false,
        );
      },
    );
    final repository = CloudWorkspaceTableRepository(store);
    expect((await repository.record('table', 'record')).id, 'record');
    expect(reads, 2);
  });

  test('cloud table scans reject repeated cursors', () async {
    var reads = 0;
    final store = CloudWorkspaceResourceStore.forTesting(
      watch: (_) => const Stream.empty(),
      patch: ({required requestId, required operations}) =>
          throw StateError('Unexpected patch'),
      putSecret: (_) => throw StateError('Unexpected credential operation'),
      mutateCredential: (_) =>
          throw StateError('Unexpected credential operation'),
      read: ({required pages, required eventLimit, afterSequence}) async {
        if (++reads > 2) throw StateError('Pagination did not stop');

        return ReadWorkspaceStateResponse(
          pages: [
            WorkspaceResourcePage(
              resourceKind: pages.single.resourceKind,
              resources: [],
              nextResourceId: 'repeated',
            ),
          ],
          currentSequence: 1,
          events: [],
          requiresSnapshot: false,
        );
      },
    );

    final repository = CloudWorkspaceTableRepository(store);
    await expectLater(
      repository.list(),
      throwsA(isA<WorkspaceTableException>()),
    );
    expect(reads, 2);
    reads = 0;
    await expectLater(
      repository.table('missing'),
      throwsA(isA<WorkspaceTableException>()),
    );
    expect(reads, 2);
  });

  test('cloud edits retain hidden links and deny redacted previews', () async {
    final now = DateTime.utc(2026);
    WorkspaceResource resource(
      WorkspaceResourceKind kind,
      String id,
      Map<String, Object?> data,
    ) => WorkspaceResource(
      workspaceId: 1,
      resourceKind: kind,
      resourceId: id,
      data: jsonEncode(data),
      revision: 1,
      createdAt: now,
      updatedAt: now,
    );
    final tableRow = resource(.table, 'source', {
      'name': 'Source',
      'labelColumnId': 'label',
      'schemaRevision': 1,
      'canManageTable': true,
      'canEditRecords': true,
      'columns': [
        {'id': 'label', 'name': 'Name', 'type': 'text'},
        {
          'id': 'link',
          'name': 'Link',
          'type': 'reference',
          'targetTableId': 'private',
          'referenceMultiple': true,
          'required': true,
        },
      ],
    });
    var recordRow = resource(.tableRecord, 'record', {
      'tableId': 'source',
      'schemaRevision': 1,
      'values': {'label': 'Before'},
      'restrictedReferenceColumns': ['link'],
    });
    var sent = <String, dynamic>{};
    var visible = true;
    final store = CloudWorkspaceResourceStore.forTesting(
      watch: (_) => const Stream.empty(),
      patch: ({required requestId, required operations}) async {
        sent = jsonDecode(
          operations.single.data ??
              (throw StateError('Missing record payload')),
        ) as Map<String, dynamic>;
        recordRow = recordRow.copyWith(
          data: jsonEncode({
            ...sent,
            'restrictedReferenceColumns': ['link'],
          }),
        );

        return PatchWorkspaceStateResponse(resources: [recordRow], sequence: 2);
      },
      putSecret: (_) => throw StateError('Unexpected credential operation'),
      mutateCredential: (_) =>
          throw StateError('Unexpected credential operation'),
      read: ({required pages, required eventLimit, afterSequence}) async =>
          ReadWorkspaceStateResponse(
            pages: [
              WorkspaceResourcePage(
                resourceKind: pages.single.resourceKind,
                resources: [
                  if (pages.single.resourceKind == .table)
                    tableRow
                  else if (visible)
                    recordRow,
                ],
              ),
            ],
            currentSequence: 1,
            events: [],
            requiresSnapshot: false,
          ),
    );
    final tables = OrganizeWorkspaceTablesUsecase(
      CloudWorkspaceTableRepository(store),
    );
    final table = await tables.table('source');
    final record = await tables.record('source', 'record');
    expect(
      WorkspaceTableConstraints.defaults(table.columns, const {}),
      isEmpty,
    );
    final edited = await tables.updateRecord(
      table: table,
      record: record,
      values: {'label': 'After'},
    );
    expect(edited.values, {'label': 'After'});
    expect(sent['values'], {'label': 'After'});
    final command = WorkspaceConversationCommandUsecase(tables: tables);
    final selection = WorkspaceContextSelection(
      workspaceId: '1',
      conversationId: 'chat',
      itemId: 'source',
      kind: 'table',
    );
    final response = await command.call(
      selection: selection,
      arguments: {'action': 'read', 'tableId': 'source'},
    );
    expect(response['records'], [
      {
        'id': 'record',
        'revision': 1,
        'values': {'label': 'After'},
        'restrictedReferenceColumns': ['link'],
      },
    ]);
    await expectLater(
      PreviewWorkspaceColumnUsecase(tables)
          .call(table: table, column: table.columns.last),
      throwsA(
        isA<WorkspaceTableException>().having(
          (error) => error.denied,
          'denied',
          true,
        ),
      ),
    );
    visible = false;
    final revoked = await command.call(
      selection: selection,
      arguments: {'action': 'read', 'tableId': 'source'},
    );
    expect(revoked['records'], isEmpty);
  });
}
