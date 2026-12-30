import 'package:auravibes_app/data/database/drift/app_database.dart';
import 'package:auravibes_app/data/repositories/local_workspace_record_query_repository.dart';
import 'package:auravibes_app/data/repositories/local_workspace_reference_repository.dart';
import 'package:auravibes_app/data/repositories/local_workspace_table_repository.dart';
import 'package:auravibes_app/data/repositories/local_workspace_view_repository.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_table.dart';
import 'package:auravibes_app/features/workspaces/models/workspace_view.dart';
import 'package:auravibes_app/features/workspaces/usecases/manage_workspace_views_usecase.dart';
import 'package:auravibes_app/features/workspaces/usecases/organize_workspace_tables_usecase.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved View persistence, repair and revision behavior', _persistence);
  test('default summaries count live table rows across pages', _countRows);
  test('summary counts match filtered rows before pagination', _filteredCount);
}

Future<void> _filteredCount() async {
  final db = AppDatabase(connection: NativeDatabase.memory());
  addTearDown(db.close);
  final workspace = await db.workspaceDao.insertWorkspace(
    .insert(name: 'Workspace', type: .local),
  );
  final tables = OrganizeWorkspaceTablesUsecase(
    LocalWorkspaceTableRepository(db, workspace.id),
  );
  final queries = LocalWorkspaceRecordQueryRepository(db, workspace.id);
  final table = await tables.create(name: 'Tasks', labelName: 'Title');
  for (final label in ['Red one', 'Red two', 'Red three', 'Blue one']) {
    final _ = await tables.createRecord(
      table: table,
      values: {table.labelColumnId: label},
    );
  }
  final summary = await queries.summarize(
    table.id,
    .new(
      search: 'RED',
      filterColumnId: table.labelColumnId,
      filterOperator: .contains,
      filterValue: 'o',
      offset: 1,
      limit: 1,
    ),
    const [],
  );
  expect(summary, {'count': 2, 'columns': isEmpty});
  await expectLater(
    queries.summarize(
      table.id,
      const .new(filterColumnId: 'missing', filterValue: 'o'),
      const [],
    ),
    throwsA(isA<WorkspaceTableException>()),
  );
}

Future<void> _countRows() async {
  final db = AppDatabase(connection: NativeDatabase.memory());
  addTearDown(db.close);
  final workspace = await db.workspaceDao.insertWorkspace(
    .insert(name: 'Workspace', type: .local),
  );
  final tables = OrganizeWorkspaceTablesUsecase(
    LocalWorkspaceTableRepository(db, workspace.id),
  );
  final queries = LocalWorkspaceRecordQueryRepository(db, workspace.id);
  final table = await tables.create(name: 'Tasks', labelName: 'Title');
  final other = await tables.create(name: 'Notes', labelName: 'Title');
  for (final target in [table, table, table, other]) {
    final _ = await tables.createRecord(
      table: target,
      values: {target.labelColumnId: 'Item'},
    );
  }
  await db.customStatement(
    'UPDATE workspace_table_records SET deleted_at = 1 '
    'WHERE id = (SELECT id FROM workspace_table_records '
    'WHERE table_id = ? LIMIT 1)',
    [table.id],
  );
  expect(
    await queries.summarize(
      table.id,
      const .new(offset: 1, limit: 1),
      const [],
    ),
    {'count': 2, 'columns': isEmpty},
  );
  expect(
    (await queries.summarize(
      table.id,
      const .new(search: 'missing'),
      const [],
    ))['count'],
    0,
  );
  await expectLater(
    queries.summarize(table.id, const .new(sortColumnId: 'missing'), const []),
    throwsA(isA<WorkspaceTableException>()),
  );
}

Future<void> _persistence() async {
  final database = AppDatabase(connection: NativeDatabase.memory());
  addTearDown(database.close);
  final _ = await database
      .into(database.workspaces)
      .insert(
        WorkspacesCompanion.insert(
          id: const Value('workspace'),
          name: 'Workspace',
          type: .local,
        ),
      );
  final tables = OrganizeWorkspaceTablesUsecase(
    LocalWorkspaceTableRepository(database, 'workspace'),
  );
  var table = await tables.create(name: 'Items', labelName: 'Title');
  final views = ManageWorkspaceViewsUsecase(
    LocalWorkspaceViewRepository(database, 'workspace'),
    tables,
    .new(LocalWorkspaceRecordQueryRepository(database, 'workspace')),
    .new(LocalWorkspaceReferenceRepository(database, 'workspace')),
  );
  final first = await views.create(
    name: 'Overview',
    table: table,
    columnIds: [table.labelColumnId],
  );
  final form = await views.create(
    name: 'Form',
    table: table,
    columnIds: [table.labelColumnId],
  );
  final savedForm = await views.save(
    .new(
      id: form.id,
      name: form.name,
      tableId: form.tableId,
      bindings: form.bindings,
      columnTypes: form.columnTypes,
      definition: .fromJson({
        'version': 1,
        'components': [
          {
            'id': 'root',
            'component': 'Column',
            'children': ['title'],
          },
          {
            'id': 'title',
            'component': 'TextField',
            'label': 'Title',
            'value': {'path': '/answers/title'},
          },
        ],
      }),
      revision: form.revision,
      action: .fromJson({
        'version': 1,
        'type': 'updateSelectedRecord',
        'inputs': {table.labelColumnId: '/answers/title'},
      }),
    ),
  );
  final persistedForm = await LocalWorkspaceViewRepository(
    database,
    'workspace',
  ).read(savedForm.id);
  expect(persistedForm.action?.inputs, {table.labelColumnId: '/answers/title'});
  expect((await views.open(first.id)).records, isEmpty);
  final record = await tables.createRecord(
    table: table,
    values: {table.labelColumnId: 'First'},
  );
  expect((await views.open(first.id)).records.single.id, record.id);
  table = await tables.renameLabel(table: table, name: 'Renamed');
  final reopened = await views.open(first.id);
  expect(reopened.needsRepair, isFalse);
  expect(reopened.view.bindings.values.single, table.labelColumnId);

  table = await tables.saveColumn(
    table: table,
    column: const WorkspaceColumn(id: '', name: 'Amount', type: .number),
  );
  final amountId = table.columns.last.id;
  final typedView = await views.create(
    name: 'Numbers',
    table: table,
    columnIds: [amountId],
  );
  table = await tables.saveColumn(
    table: table,
    column: .new(id: amountId, name: 'Amount'),
  );
  expect((await views.open(typedView.id)).needsRepair, isTrue);
  await expectLater(
    views.restore(typedView, typedView, requestId: 'invalid-restore'),
    throwsA(isA<WorkspaceTableException>()),
  );
  final second = await views.save(first, requestId: 'save-once');
  expect(
    (await views.save(first, requestId: 'save-once')).revision,
    second.revision,
  );
  await expectLater(views.save(first), throwsA(isA<WorkspaceTableException>()));
  final restored = await views.restore(
    second,
    (await views.history(first.id)).first,
    requestId: 'restore-first',
  );
  expect(restored.revision, 3);
  expect((await views.history(first.id)).length, 3);
  final _ = await database
      .into(database.workspaces)
      .insert(
        WorkspacesCompanion.insert(
          id: const Value('foreign'),
          name: 'Other',
          type: .local,
        ),
      );
  final foreignTables = OrganizeWorkspaceTablesUsecase(
    LocalWorkspaceTableRepository(database, 'foreign'),
  );
  final other = ManageWorkspaceViewsUsecase(
    LocalWorkspaceViewRepository(database, 'foreign'),
    foreignTables,
    .new(LocalWorkspaceRecordQueryRepository(database, 'foreign')),
    .new(LocalWorkspaceReferenceRepository(database, 'foreign')),
  );
  final foreignTable = await foreignTables.create(
    name: 'Foreign',
    labelName: 'Title',
  );
  final forged = WorkspaceView(
    id: first.id,
    name: 'Forged',
    tableId: foreignTable.id,
    bindings: {'field0': foreignTable.labelColumnId},
    columnTypes: {foreignTable.labelColumnId: 'text'},
    definition: first.definition,
    revision: 0,
  );
  await expectLater(
    other.save(forged),
    throwsA(isA<WorkspaceTableException>()),
  );
  expect((await views.open(first.id)).view.name, 'Overview');
  await expectLater(
    other.open(first.id),
    throwsA(isA<WorkspaceTableException>()),
  );
}
