import 'dart:convert';

import 'package:auravibes_server/src/features/workspaces/repositories/cloud_workspace_repository.dart'
    as workspace_repo;
import 'package:auravibes_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Workspace record queries', (sessionBuilder, endpoints) {
    test(
      'bounded authenticated queries preserve search and stable pages',
      () async {
        final userId = const Uuid().v4().toString();
        final authenticated = sessionBuilder.copyWith(
          authentication: .authenticationInfo(userId, const {}),
        );
        final session = authenticated.build();
        await AuthUser.db.insertRow(
          session,
          .new(id: .fromString(userId), scopeNames: const {}),
        );
        await EmailAccount.db.insertRow(
          session,
          .new(
            authUserId: .fromString(userId),
            email: '$userId@example.com',
            passwordHash: 'unused',
          ),
        );
        final repository = workspace_repo.CloudWorkspaceRepository();
        final workspace = await repository.createWorkspace(
          session,
          name: 'Tables',
          ownerUserId: userId,
          now: DateTime.now().toUtc(),
        );

        Future<PatchWorkspaceStateResponse> patch(
          List<WorkspacePatchOperation> operations,
        ) => endpoints.workspaceState.patch(
          authenticated,
          .new(
            workspaceId: workspace.id!,
            requestId: const Uuid().v4().toString(),
            operations: operations,
          ),
        );
        await patch([
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .table,
            resourceId: 'query-table',
            data: jsonEncode({
              'name': 'Query',
              'labelColumnId': 'label',
              'schemaRevision': 1,
              'columns': [
                {'id': 'label', 'name': 'Title', 'type': 'text'},
              ],
            }),
            fieldMask: const [],
          ),
        ]);
        for (final entry in {
          'a': 'Zulu',
          'b': 'Alpha',
          'c': 'Other',
          'd': '${String.fromCharCode(0xc9)}cho',
          'e': '${String.fromCharCode(0xe9)}cho',
        }.entries) {
          await patch([
            WorkspacePatchOperation(
              operation: .create,
              resourceKind: .tableRecord,
              resourceId: entry.key,
              data: jsonEncode({
                'tableId': 'query-table',
                'schemaRevision': 1,
                'values': {'label': entry.value},
              }),
              fieldMask: const [],
            ),
          ]);
        }
        final memberId = const Uuid().v4().toString();
        final member = sessionBuilder.copyWith(
          authentication: .authenticationInfo(memberId, const {}),
        );
        await AuthUser.db.insertRow(
          session,
          .new(id: .fromString(memberId), scopeNames: const {}),
        );
        await EmailAccount.db.insertRow(
          session,
          .new(
            authUserId: .fromString(memberId),
            email: '$memberId@example.com',
            passwordHash: 'unused',
          ),
        );
        await WorkspaceMember.db.insertRow(
          session,
          .new(
            workspaceId: workspace.id!,
            userId: memberId,
            role: 'member',
            revision: 1,
            createdAt: DateTime.now().toUtc(),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
        await expectLater(
          endpoints.workspaceState.queryRecords(
            member,
            workspace.id!,
            'query-table',
            '{}',
          ),
          throwsA(
            isA<CloudWorkspaceException>().having(
              (error) => error.code,
              'code',
              CloudWorkspaceErrorCode.permissionDenied,
            ),
          ),
        );
        Future<void> grant(int revision, Map<String, String> access) async {
          await patch([
            WorkspacePatchOperation(
              operation: .update,
              resourceKind: .table,
              resourceId: 'query-table',
              data: jsonEncode({
                'name': 'Query',
                'labelColumnId': 'label',
                'schemaRevision': 1,
                'columns': [
                  {'id': 'label', 'name': 'Title', 'type': 'text'},
                ],
                'memberAccess': access,
              }),
              fieldMask: const [],
              expectedRevision: revision,
            ),
          ]);
        }

        await grant(1, {memberId: 'read'});
        expect(
          (await endpoints.workspaceState.queryRecords(
            member,
            workspace.id!,
            'query-table',
            '{}',
          )).length,
          5,
        );
        await grant(2, {});
        await expectLater(
          endpoints.workspaceState.queryRecords(
            member,
            workspace.id!,
            'query-table',
            '{}',
          ),
          throwsA(isA<CloudWorkspaceException>()),
        );
        final first = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'query-table',
          jsonEncode({'limit': 1}),
        );
        expect(first.map((row) => row.resourceId), ['b', 'c']);
        final search = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'query-table',
          jsonEncode({'search': 'zU'}),
        );
        expect(search.single.resourceId, 'a');
        final accented = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'query-table',
          jsonEncode({'search': String.fromCharCode(0xc9)}),
        );
        expect(accented.single.resourceId, 'd');
        await patch([
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .table,
            resourceId: 'numeric',
            data: jsonEncode({
              'name': 'Numbers',
              'schemaRevision': 1,
              'labelColumnId': 'label',
              'columns': [
                {'id': 'label', 'name': 'Title', 'type': 'text'},
                {'id': 'quantity', 'name': 'Quantity', 'type': 'number'},
              ],
            }),
            fieldMask: const [],
          ),
        ]);
        for (final amount in [
          10,
          2,
          -9007199254740992,
          int.parse('-9007199254740993'),
        ]) {
          await patch([
            WorkspacePatchOperation(
              operation: .create,
              resourceKind: .tableRecord,
              resourceId: 'numeric-$amount',
              data: jsonEncode({
                'tableId': 'numeric',
                'schemaRevision': 1,
                'values': {'label': 'Value $amount', 'quantity': amount},
              }),
              fieldMask: const [],
            ),
          ]);
        }
        final numeric = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'numeric',
          jsonEncode({'sortColumnId': 'quantity'}),
        );
        expect(numeric.map((row) => row.resourceId), [
          'numeric--9007199254740993',
          'numeric--9007199254740992',
          'numeric-2',
          'numeric-10',
        ]);
        final equivalentNumbers = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'numeric',
          jsonEncode({'filterColumnId': 'quantity', 'filterValue': '2.0'}),
        );
        expect(equivalentNumbers.map((row) => row.resourceId), ['numeric-2']);
        await expectLater(
          endpoints.workspaceState.queryRecords(
            authenticated,
            workspace.id!,
            'numeric',
            jsonEncode({
              'filterColumnId': 'quantity',
              'filterValue': 'invalid',
            }),
          ),
          throwsA(
            isA<CloudWorkspaceException>().having(
              (error) => error.code,
              'code',
              CloudWorkspaceErrorCode.validationFailed,
            ),
          ),
        );
        final rounded = await endpoints.workspaceState.queryRecords(
          authenticated,
          workspace.id!,
          'numeric',
          jsonEncode({
            'filterColumnId': 'quantity',
            'filterValue': '-9007199254740993.0',
          }),
        );
        expect(rounded.map((row) => row.resourceId), [
          'numeric--9007199254740992',
        ]);

        await patch([
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .table,
            resourceId: 'exact',
            data: jsonEncode({
              'name': 'Exact',
              'schemaRevision': 1,
              'labelColumnId': 'label',
              'columns': [
                {'id': 'label', 'name': 'Title', 'type': 'text'},
                {'id': 'cost', 'name': 'Cost', 'type': 'money'},
                {
                  'id': 'instant',
                  'name': 'Instant',
                  'type': 'timestamp',
                  'timeZone': 'UTC',
                },
              ],
            }),
            fieldMask: const [],
          ),
        ]);
        final exactValues = [
          {"id": "a", "currency": "USD", "amount": "-9007199254740993.00001"},
          {"id": "b", "currency": "USD", "amount": "-9007199254740993.00002"},
          {"id": "c", "currency": "USD", "amount": "0.00"},
          {"id": "d", "currency": "USD", "amount": "-0"},
          {"id": "e", "currency": "USD", "amount": "9007199254740993.00001"},
          {"id": "f", "currency": "EUR", "amount": "1000000000000000000000"},
          {"id": "g", "currency": "USD", "amount": "-10"},
          {"id": "h", "currency": "USD", "amount": "-2"},
          {"id": "i", "currency": "USD", "amount": "2.00000"},
          {"id": "j", "currency": "USD", "amount": "2"},
          {"id": "k", "currency": "USD", "amount": "0.000000000000000000001"},
          {"id": "l", "currency": "USD", "amount": "-0.000000000000000000001"},
          {"id": "m", "currency": "USD", "amount": "10"},
          {"id": "n", "currency": "USD", "amount": "9007199254740993.00002"},
          {"id": "o", "currency": "USD", "amount": "-0.00"},
          {"id": "p", "currency": "USD", "amount": "100"},
          {"id": "q", "currency": "JPY", "amount": "0"},
        ];
        for (final value in exactValues) {
          final id = value['id']!;
          final instant = switch (id) {
            'a' => '2026-10-23T10:00:00Z',
            'b' => '2026-10-23T10:00:00.000000Z',
            'c' => '2026-10-23T10:00:00.1Z',
            _ => '2026-10-23T10:00:00.000001Z',
          };
          await patch([
            WorkspacePatchOperation(
              operation: .create,
              resourceKind: .tableRecord,
              resourceId: 'exact-$id',
              data: jsonEncode({
                'tableId': 'exact',
                'schemaRevision': 1,
                'values': {
                  'label': id,
                  'instant': instant,
                  'cost': {
                    'currency': value['currency'],
                    'amount': value['amount'],
                  },
                },
              }),
              fieldMask: const [],
            ),
          ]);
        }
        await patch([
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .tableRecord,
            resourceId: 'exact-z',
            data: jsonEncode({
              'tableId': 'exact',
              'schemaRevision': 1,
              'values': {'label': 'z'},
            }),
            fieldMask: const [],
          ),
        ]);
        Future<List<String>> exactQuery(Map<String, Object?> query) async =>
            (await endpoints.workspaceState.queryRecords(
              authenticated,
              workspace.id!,
              'exact',
              jsonEncode(query),
            )).map((row) => row.resourceId.replaceFirst('exact-', '')).toList();
        // Expected orders derived independently with Python decimal.Decimal.
        expect(await exactQuery({'sortColumnId': 'cost'}), [
          'z',
          'f',
          'q',
          'b',
          'a',
          'g',
          'h',
          'l',
          'c',
          'd',
          'o',
          'k',
          'i',
          'j',
          'm',
          'p',
          'e',
          'n',
        ]);
        expect(await exactQuery({'sortColumnId': 'cost', 'descending': true}), [
          'n',
          'e',
          'p',
          'm',
          'i',
          'j',
          'k',
          'c',
          'd',
          'o',
          'l',
          'h',
          'g',
          'a',
          'b',
          'q',
          'f',
          'z',
        ]);
        expect(
          await exactQuery({'sortColumnId': 'cost', 'offset': 2, 'limit': 2}),
          ['q', 'b', 'a'],
        );
        final instants = await exactQuery({'sortColumnId': 'instant'});
        expect(instants.take(3), ['z', 'a', 'b']);
        expect(instants.last, 'c');
        expect(
          await exactQuery({
            'filterColumnId': 'instant',
            'filterValue': '2026-10-23T10:00:00.0Z',
          }),
          ['a', 'b'],
        );
        expect(
          await exactQuery({
            'filterColumnId': 'cost',
            'filterValue': '{"currency":"USD","amount":"0"}',
          }),
          ['c', 'd', 'o'],
        );
        for (final invalid in [('instant', 'invalid'), ('cost', '{')]) {
          await expectLater(
            exactQuery({
              'filterColumnId': invalid.$1,
              'filterValue': invalid.$2,
            }),
            throwsA(
              isA<CloudWorkspaceException>().having(
                (error) => error.code,
                'code',
                CloudWorkspaceErrorCode.validationFailed,
              ),
            ),
          );
        }
        expect(
          await exactQuery({
            'filterColumnId': 'label',
            'filterValue': 'A',
            'filterOperator': 'contains',
          }),
          ['a'],
        );
        for (final operator in ['greaterThan', 'contains']) {
          await expectLater(
            exactQuery({
              'filterColumnId': 'cost',
              'filterValue': '{"currency":"USD","amount":"0"}',
              'filterOperator': operator,
            }),
            throwsA(
              isA<CloudWorkspaceException>().having(
                (error) => error.code,
                'code',
                CloudWorkspaceErrorCode.validationFailed,
              ),
            ),
          );
        }
        final largeAmount = '0.${'0' * 16381}1';
        final largeValue = {'currency': 'USD', 'amount': largeAmount};
        await patch([
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .tableRecord,
            resourceId: 'exact-large',
            data: jsonEncode({
              'tableId': 'exact',
              'schemaRevision': 1,
              'values': {'label': 'Large', 'cost': largeValue},
            }),
            fieldMask: const [],
          ),
        ]);
        expect(
          await exactQuery({
            'filterColumnId': 'cost',
            'filterValue': jsonEncode(largeValue),
          }),
          ['large'],
        );
        for (final id in ['tie-a', 'tie-A']) {
          await patch([
            WorkspacePatchOperation(
              operation: .create,
              resourceKind: .tableRecord,
              resourceId: id,
              data: jsonEncode({
                'tableId': 'query-table',
                'schemaRevision': 1,
                'values': {'label': 'Tie'},
              }),
              fieldMask: const [],
            ),
          ]);
        }
        for (final descending in [false, true]) {
          final tied = {
            'filterColumnId': 'label',
            'filterValue': 'Tie',
            'descending': descending,
            'limit': 1,
          };
          final rows = await endpoints.workspaceState.queryRecords(
            authenticated,
            workspace.id!,
            'query-table',
            jsonEncode(tied),
          );
          expect(rows.map((row) => row.resourceId), ['tie-A', 'tie-a']);
          final next = await endpoints.workspaceState.queryRecords(
            authenticated,
            workspace.id!,
            'query-table',
            jsonEncode({...tied, 'offset': 1}),
          );
          expect(next.map((row) => row.resourceId), ['tie-a']);
        }
        final targetSchema = {
          'name': 'Targets',
          'labelColumnId': 'label',
          'schemaRevision': 1,
          'columns': [
            {'id': 'label', 'name': 'Title', 'type': 'text'},
          ],
        };
        final sourceSchema = {
          'name': 'Sources',
          'labelColumnId': 'label',
          'schemaRevision': 1,
          'memberAccess': {memberId: 'read'},
          'columns': [
            {'id': 'label', 'name': 'Title', 'type': 'text'},
            {
              'id': 'link',
              'name': 'Related',
              'type': 'reference',
              'targetTableId': 'reference-target',
              'referenceMultiple': false,
            },
            {
              'id': 'links',
              'name': 'Related many',
              'type': 'reference',
              'targetTableId': 'reference-target',
              'referenceMultiple': true,
            },
            {
              'id': 'tags',
              'name': 'Tags',
              'type': 'multiSelect',
              'options': ['One', 'Two'],
            },
          ],
        };
        for (final operation in [
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .table,
            resourceId: 'reference-target',
            data: jsonEncode(targetSchema),
            fieldMask: const [],
          ),
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .tableRecord,
            resourceId: 'hidden-target-record',
            data: jsonEncode({
              'tableId': 'reference-target',
              'schemaRevision': 1,
              'values': {'label': 'Private target'},
            }),
            fieldMask: const [],
          ),
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .table,
            resourceId: 'reference-source',
            data: jsonEncode(sourceSchema),
            fieldMask: const [],
          ),
          WorkspacePatchOperation(
            operation: .create,
            resourceKind: .tableRecord,
            resourceId: 'source-record',
            data: jsonEncode({
              'tableId': 'reference-source',
              'schemaRevision': 1,
              'values': {
                'label': 'Source',
                'link': 'hidden-target-record',
                'links': ['hidden-target-record'],
                'tags': ['One', 'Two'],
              },
            }),
            fieldMask: const [],
          ),
        ]) {
          await patch([operation]);
        }
        Future<WorkspaceResource> sourceQuery() async =>
            (await endpoints.workspaceState.queryRecords(
              member,
              workspace.id!,
              'reference-source',
              jsonEncode({'filterColumnId': 'label', 'filterValue': 'Source'}),
            )).single;
        Future<List<WorkspaceResource>> referenceFilter({
          String column = 'link',
          String id = 'hidden-target-record',
        }) => endpoints.workspaceState.queryRecords(
          member,
          workspace.id!,
          'reference-source',
          jsonEncode({'filterColumnId': column, 'filterValue': id, 'limit': 1}),
        );
        Future<Map<String, dynamic>> referenceSummary({
          bool filtered = true,
        }) async => jsonDecode(
          await endpoints.workspaceState.summarizeRecords(
            member,
            .new(
              workspaceId: workspace.id!,
              tableId: 'reference-source',
              queryJson: jsonEncode(
                filtered
                    ? {
                        'filterColumnId': 'link',
                        'filterValue': 'hidden-target-record',
                      }
                    : <String, Object?>{},
              ),
              columnIds: ['link', 'links'],
            ),
          ),
        ) as Map<String, dynamic>;
        Future<void> deniedFilter({
          int expectedCount = 1,
          bool validSource = true,
        }) async {
          await expectLater(
            referenceFilter(),
            throwsA(
              isA<CloudWorkspaceException>().having(
                (error) => error.code,
                'code',
                CloudWorkspaceErrorCode.permissionDenied,
              ),
            ),
          );
          await expectLater(
            referenceSummary(),
            throwsA(
              isA<CloudWorkspaceException>().having(
                (error) => error.code,
                'code',
                CloudWorkspaceErrorCode.permissionDenied,
              ),
            ),
          );
          if (!validSource) {
            await expectLater(
              referenceSummary(filtered: false),
              throwsA(isA<CloudWorkspaceException>()),
            );
            return;
          }
          final summary = await referenceSummary(filtered: false);
          expect(summary['count'], expectedCount);
          final columns = summary['columns'] as Map;
          expect((columns['link'] as Map)['present'], 0);
          expect((columns['links'] as Map)['present'], 0);
        }

        await deniedFilter();
        final deniedReference = await sourceQuery();
        expect(deniedReference.data, isNot(contains('hidden-target-record')));
        expect(
          jsonDecode(deniedReference.data),
          containsPair('restrictedReferenceColumns', ['link', 'links']),
        );
        await patch([
          WorkspacePatchOperation(
            operation: .update,
            resourceKind: .table,
            resourceId: 'reference-target',
            data: jsonEncode({
              ...targetSchema,
              'memberAccess': {memberId: 'read'},
            }),
            fieldMask: const [],
            expectedRevision: 1,
          ),
        ]);
        expect((await referenceFilter()).single.resourceId, 'source-record');
        expect((await referenceSummary())['count'], 1);
        expect(
          (await referenceFilter(column: 'links')).single.resourceId,
          'source-record',
        );
        await expectLater(
          referenceFilter(id: 'source-record'),
          throwsA(isA<CloudWorkspaceException>()),
        );
        final otherRecords = [
          for (var index = 0; index < 55; index++)
            WorkspacePatchOperation(
              operation: .create,
              resourceKind: .tableRecord,
              resourceId: 'source-other-$index',
              data: jsonEncode({
                'tableId': 'reference-source',
                'schemaRevision': 1,
                'values': {
                  'label': 'A $index',
                  'tags': ['One'],
                },
              }),
              fieldMask: const [],
            ),
        ];
        await patch(otherRecords.take(50).toList());
        await patch(otherRecords.skip(50).toList());
        final tags = await endpoints.workspaceState.queryRecords(
          member,
          workspace.id!,
          'reference-source',
          jsonEncode({
            'filterColumnId': 'tags',
            'filterOperator': 'contains',
            'filterValue': 'Two',
            'limit': 1,
          }),
        );
        expect(tags.single.resourceId, 'source-record');
        final grantedReference =
            jsonDecode((await sourceQuery()).data) as Map<String, dynamic>;
        expect(grantedReference['restrictedReferenceColumns'], isEmpty);
        expect(
          grantedReference['values'],
          containsPair('link', 'hidden-target-record'),
        );
        await patch([
          WorkspacePatchOperation(
            operation: .update,
            resourceKind: .table,
            resourceId: 'reference-target',
            data: jsonEncode({
              ...targetSchema,
              'memberAccess': <String, String>{},
            }),
            fieldMask: const [],
            expectedRevision: 2,
          ),
        ]);
        await deniedFilter(expectedCount: 56);
        final revokedPage = await endpoints.workspaceState.queryRecords(
          member,
          workspace.id!,
          'reference-source',
          jsonEncode({'limit': 100}),
        );
        expect(revokedPage, hasLength(56));
        for (final row in revokedPage) {
          expect(row.data, isNot(contains('hidden-target-record')));
          expect(
            jsonDecode(row.data),
            containsPair('restrictedReferenceColumns', ['link', 'links']),
          );
        }
        final revokedReference = await sourceQuery();
        expect(revokedReference.data, isNot(contains('hidden-target-record')));
        expect(
          jsonDecode(revokedReference.data),
          containsPair('restrictedReferenceColumns', ['link', 'links']),
        );
        final malformedSource = (await WorkspaceResource.db.findFirstRow(
          session,
          where: (row) =>
              row.workspaceId.equals(workspace.id!) &
              row.resourceKind.equals(WorkspaceResourceKind.table) &
              row.resourceId.equals('reference-source'),
        ))!;
        final malformedData =
            jsonDecode(malformedSource.data) as Map<String, dynamic>;
        final _ = await WorkspaceResource.db.updateRow(
          session,
          malformedSource.copyWith(
            data: jsonEncode({
              ...malformedData,
              'columns': [
                for (final column in malformedData['columns'] as List<dynamic>)
                  if ((column as Map<String, dynamic>)['id'] == 'link')
                    {...column, 'targetTableId': null}
                  else
                    column,
              ],
            }),
          ),
        );
        await deniedFilter(validSource: false);
        await expectLater(
          endpoints.workspaceState.queryRecords(
            authenticated,
            workspace.id!,
            'query-table',
            jsonEncode({'limit': 101}),
          ),
          throwsA(isA<CloudWorkspaceException>()),
        );
        await expectLater(
          endpoints.workspaceState.queryRecords(
            sessionBuilder,
            workspace.id!,
            'query-table',
            '{}',
          ),
          throwsA(anything),
        );
      },
    );
  });
}
