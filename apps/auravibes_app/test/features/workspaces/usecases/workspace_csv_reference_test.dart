import 'package:auravibes_app/features/workspaces/models/workspace_csv_input.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_record_query.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/usecases/workspace_csv_values.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('repeated labels resolve within one preview', () async {
    final repository = _References();
    final decoder = WorkspaceCsvValues(repository);
    for (var i = 0; i < 50; i++) {
      expect(await decoder.decode(_column, 'Paris'), 'city0');
    }
    expect(repository.pages, 10);
    final next = WorkspaceCsvValues(repository);
    expect(await next.decode(_column, 'Paris'), 'city0');
    expect(repository.pages, 20);
  });

  test('a failed page can be retried without a partial result', () async {
    final repository = _References()..failSecondPage = true;
    final decoder = WorkspaceCsvValues(repository);
    await expectLater(
      decoder.decode(_column, 'Paris'),
      throwsA(isA<WorkspaceTableException>()),
    );
    repository.failSecondPage = false;
    expect(await decoder.decode(_column, 'Paris'), 'city0');
    expect(repository.pages, 12);
    await expectLater(decoder.decode(_column, 'Other'), throwsFormatException);
  });
}

const _column = WorkspaceColumn(
  id: 'city',
  name: 'City',
  type: .reference,
  targetTableId: 'cities',
);

class _References implements WorkspaceCsvRepository {
  int pages = 0;
  bool failSecondPage = false;

  @override
  Future<WorkspaceTable> table(String id) async => WorkspaceTable(
    id: id,
    name: 'Cities',
    labelColumnId: 'name',
    columns: const [WorkspaceColumn(id: 'name', name: 'Name')],
    revision: 1,
    schemaRevision: 1,
  );

  @override
  Future<WorkspaceRecordPage> query(
    String tableId,
    WorkspaceRecordQuery query,
  ) async {
    pages++;
    if (failSecondPage && query.offset == 100) {
      throw const WorkspaceTableException();
    }
    return WorkspaceRecordPage(
      records: List.generate(100, (i) {
        final index = query.offset + i;
        return WorkspaceRecord(
          id: 'city$index',
          tableId: tableId,
          values: {'name': index == 0 ? 'Paris' : 'Other'},
          revision: 1,
        );
      }),
      hasMore: query.offset < 900,
    );
  }

  @override
  Future<bool> readableDeletedReference(String tableId, String recordId) =>
      throw UnsupportedError('Unexpected lookup');

  @override
  Future<void> write(
    WorkspaceCsvPreview preview, {
    required bool previewOnly,
  }) => throw UnsupportedError('Unexpected write');
}
