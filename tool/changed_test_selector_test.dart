import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'changed_test_selector.dart';

void main() {
  test('docs-only diff returns none', () {
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('README.md')],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.none);
    expect(result.packages, isEmpty);
  });

  test('audit screenshot sidecars preserve affected test selection', () {
    for (final change in [
      const ChangedFile.added('docs/audits/example/after.json'),
      const ChangedFile.modified('docs/audits/example/after.json'),
      const ChangedFile.deleted('docs/audits/example/after.json'),
      const ChangedFile.renamed(
        oldPath: 'docs/audits/example/before.json',
        newPath: 'docs/audits/example/after.json',
      ),
    ]) {
      final result = selectChangedTests(
        changes: [
          change,
          const ChangedFile.modified('packages/core/lib/leaf.dart'),
        ],
        headSources: _sources,
        baseSources: _sources,
        packageRoots: _roots,
      );
      expect(result.mode, SelectionMode.affected, reason: change.status);
      expect(
        result.packages['packages/core'],
        contains('test/behavior_test.dart'),
      );
    }
  });

  test('audit sidecars alone select no Dart tests', () {
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('docs/audits/example/after.json')],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );
    expect(result.mode, SelectionMode.none);
  });

  test(
    'runtime JSON and audit sidecars moved outside docs remain conservative',
    () {
      for (final change in [
        const ChangedFile.modified('apps/example/assets/config.json'),
        const ChangedFile.modified('docs/audits/example/assets/config.json'),
        const ChangedFile.modified('docs/audits/example/generated/config.json'),
        const ChangedFile.renamed(
          oldPath: 'docs/audits/example/before.json',
          newPath: 'apps/example/test/fixtures/before.json',
        ),
      ]) {
        final result = selectChangedTests(
          changes: [
            change,
            const ChangedFile.modified('packages/core/lib/leaf.dart'),
          ],
          headSources: _sources,
          baseSources: _sources,
          packageRoots: _roots,
        );
        expect(result.mode, SelectionMode.full, reason: change.status);
      }
    },
  );

  test('skill guidance and eval metadata select no Dart tests', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified('.agents/skills/example/SKILL.md'),
        const ChangedFile.modified('.agents/skills/example/evals/evals.json'),
      ],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.none);
    expect(result.packages, isEmpty);
  });

  test('skill executable assets use conservative full selection', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified(
          '.agents/skills/example/scripts/validate.py',
        ),
      ],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.full);
  });

  test('non-Dart non-global diff returns none', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified('.pi/pi-lsp.json'),
        const ChangedFile.modified('.pi/settings.json'),
        const ChangedFile.modified('sonar-project.properties'),
      ],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.none);
    expect(result.packages, isEmpty);
  });

  test('non-Dart runtime input returns full', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified(
          'apps/server/migrations/20260713134310558-final/migration.sql',
        ),
      ],
      headSources: {},
      baseSources: {},
      packageRoots: {'server': 'apps/server'},
    );

    expect(result.mode, SelectionMode.full);
  });

  test('non-Dart runtime input returns full beside package Dart', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified(
          'apps/server/migrations/20260713134310558-final/migration.sql',
        ),
        const ChangedFile.modified('packages/core/lib/leaf.dart'),
      ],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: {..._roots, 'server': 'apps/server'},
    );

    expect(result.mode, SelectionMode.full);
  });

  test('non-scoped changes do not force full beside package Dart', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified('.pi/new-config.json'),
        const ChangedFile.modified('sonar-project.properties'),
        const ChangedFile.modified('.agents/skills/example/evals/evals.json'),
        const ChangedFile.modified('packages/core/lib/leaf.dart'),
      ],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );

    expect(result.mode, SelectionMode.affected);
    expect(result.packages['packages/core'], [
      'test/behavior_test.dart',
      'test/transitive_behavior_test.dart',
    ]);
  });

  test('global change remains full beside non-scoped paths', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified('.github/workflows/ci.yml'),
        const ChangedFile.modified('.pi/pi-lsp.json'),
        const ChangedFile.modified('sonar-project.properties'),
      ],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.full);
  });

  test('package runtime config change returns full', () {
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/pubspec.yaml')],
      headSources: {},
      baseSources: {},
      packageRoots: {},
    );

    expect(result.mode, SelectionMode.full);
  });

  test('global classification precedes documentation classification', () {
    for (final path in [
      '.github/README.md',
      'tool/README.md',
      'assets/LICENSE',
    ]) {
      final result = selectChangedTests(
        changes: [ChangedFile.modified(path)],
        headSources: {},
        baseSources: {},
        packageRoots: {},
      );
      expect(result.mode, SelectionMode.full, reason: path);
    }
  });

  test('malformed changed file records return full', () {
    final malformed = [
      ChangedFile(status: 'modified'),
      ChangedFile(status: 'added', oldPath: 'old.dart'),
      ChangedFile(status: 'deleted', newPath: 'new.dart'),
      ChangedFile(status: 'renamed', newPath: 'new.dart'),
    ];

    for (final change in malformed) {
      final result = selectChangedTests(
        changes: [change],
        headSources: {},
        baseSources: {},
        packageRoots: {},
      );
      expect(result.mode, SelectionMode.full, reason: change.status);
    }
  });

  test('result serializes mode and omits empty packages for none/full', () {
    final none = SelectionResult(
      mode: .none,
      packages: {},
      reason: 'No executable test input.',
    );
    final full = SelectionResult(
      mode: .full,
      packages: {},
      reason: 'Global or ambiguous test input.',
    );

    expect(none.toJson(), {
      'mode': 'none',
      'reason': 'No executable test input.',
    });
    expect(full.toJson(), {
      'mode': 'full',
      'reason': 'Global or ambiguous test input.',
    });
  });

  test('result serializes affected package paths', () {
    final result = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/core_test.dart'],
      },
      reason: 'reverse import impact',
    );

    expect(result.toJson(), {
      'mode': 'affected',
      'packages': {
        'packages/core': ['test/core_test.dart'],
      },
      'reason': 'reverse import impact',
    });
  });

  test('rejects unsupported status at runtime', () {
    expect(() => ChangedFile(status: 'unsupported'), throwsArgumentError);
  });

  test('freezes result package inputs and outputs', () {
    final paths = ['test/core_test.dart'];
    final packages = <String, List<String>>{'packages/core': paths};
    final result = SelectionResult(
      mode: .affected,
      packages: packages,
      reason: 'reverse import impact',
    );

    paths.add('test/other_test.dart');
    packages['packages/other'] = ['test/other_test.dart'];

    expect(result.packages, {
      'packages/core': ['test/core_test.dart'],
    });
    expect(
      () => result.packages['packages/core']!.add('test/other_test.dart'),
      throwsUnsupportedError,
    );
    expect(
      () => result.packages['packages/other'] = ['test/other_test.dart'],
      throwsUnsupportedError,
    );
  });

  test('parses NUL-delimited status and keeps renames atomic', () {
    final changes = parseNameStatus(
      'A\u0000packages/core/lib/new.dart\u0000'
      'M\u0000packages/core/lib/changed.dart\u0000'
      'D\u0000packages/core/lib/deleted.dart\u0000'
      'R100\u0000packages/core/lib/old.dart\u0000'
      'packages/core/lib/new-name.dart\u0000',
    );

    expect(changes.map((change) => change.status), [
      'added',
      'modified',
      'deleted',
      'renamed',
    ]);
    expect(changes.last.oldPath, 'packages/core/lib/old.dart');
    expect(changes.last.newPath, 'packages/core/lib/new-name.dart');
    expect(
      () => parseNameStatus('R100\u0000only-old.dart\u0000'),
      throwsFormatException,
    );
  });

  test(
    'repository selector includes current worktree and untracked tests',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final renameSource = File(
        '${root.path}/packages/core/test/rename_me_test.dart',
      );
      final _ = await renameSource.writeAsString(
        '// ${String.fromCharCode(0x2615)}\nvoid main() {}',
      );
      final _ = await File('${root.path}/packages/core/test/empty.dart')
          .create();
      final _ = await _git(root, ['init', '--quiet']);
      final _ = await _git(root, ['add', '.']);
      final _ = await _git(root, [
        '-c',
        'user.name=Fixture',
        '-c',
        'user.email=fixture@example.invalid',
        '-c',
        'commit.gpgsign=false',
        'commit',
        '--quiet',
        '-m',
        'base',
      ]);
      final base = await _git(root, ['rev-parse', 'HEAD']);

      final modifiedTest = File(
        '${root.path}/packages/core/test/behavior_test.dart',
      );
      final _ = await modifiedTest.writeAsString(
        'void main() { final changed = true; }\n',
      );
      var selection = await selectRepository(
        rootPath: root.path,
        base: base,
        head: base,
        includeWorkingTree: true,
      );
      expect(selection.mode, SelectionMode.affected);
      expect(
        selection.packages['packages/core'],
        contains('test/behavior_test.dart'),
      );

      final addedTest = File('${root.path}/packages/core/test/added_test.dart');
      final _ = await addedTest.writeAsString('void main() {}\n');
      selection = await selectRepository(
        rootPath: root.path,
        base: base,
        head: base,
        includeWorkingTree: true,
      );
      expect(
        selection.packages['packages/core'],
        contains('test/added_test.dart'),
      );

      final _ = await _git(root, [
        'mv',
        'packages/core/test/rename_me_test.dart',
        'packages/core/test/renamed_test.dart',
      ]);
      selection = await selectRepository(
        rootPath: root.path,
        base: base,
        head: base,
        includeWorkingTree: true,
      );
      expect(
        selection.packages['packages/core'],
        contains('test/renamed_test.dart'),
      );

      final _ = await modifiedTest.delete();
      selection = await selectRepository(
        rootPath: root.path,
        base: base,
        head: base,
        includeWorkingTree: true,
      );
      expect(
        selection.packages['packages/core'],
        isNot(contains('test/behavior_test.dart')),
      );

      final unknown = File('${root.path}/unclassified/input.dat');
      final _ = await unknown.parent.create(recursive: true);
      final _ = await unknown.writeAsString('unknown input');
      selection = await selectRepository(
        rootPath: root.path,
        base: base,
        head: base,
        includeWorkingTree: true,
      );
      expect(selection.mode, SelectionMode.full);
      expect(selection.reason, 'Unsupported test input.');
    },
  );

  test('classifies global changes before loading the workspace', () async {
    final root = await Directory.systemTemp.createTemp('selector-global-');
    addTearDown(() => root.delete(recursive: true));
    final _ = await _git(root, ['init', '--quiet']);
    final _ = await _git(root, [
      '-c',
      'user.name=Fixture',
      '-c',
      'user.email=fixture@example.invalid',
      '-c',
      'commit.gpgsign=false',
      'commit',
      '--quiet',
      '--allow-empty',
      '-m',
      'base',
    ]);
    final _ = await File('${root.path}/pubspec.yaml').writeAsString('invalid');

    final result = await selectRepository(
      rootPath: root.path,
      base: 'HEAD',
      head: 'HEAD',
      includeWorkingTree: true,
    );

    expect(result.mode, SelectionMode.full);
    expect(result.reason, 'Global or ambiguous test input.');
  });

  test(
    'repository selector reports snapshot failures as full fallback',
    () async {
      final root = await Directory.systemTemp.createTemp('selector-failure-');
      addTearDown(() => root.delete(recursive: true));
      final result = await selectRepository(
        rootPath: root.path,
        base: 'HEAD',
        head: 'HEAD',
        includeWorkingTree: true,
      );

      expect(result.mode, SelectionMode.full);
      expect(result.reason, startsWith('Repository snapshot failed:'));
    },
  );

  test('selects direct, transitive, shared, and cross-package consumers', () {
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/leaf.dart')],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );

    expect(result.mode, SelectionMode.affected);
    expect(result.packages, {
      'packages/core': [
        'test/behavior_test.dart',
        'test/transitive_behavior_test.dart',
      ],
      'packages/ui': ['test/widget_render_test.dart'],
    });
  });

  test('selects every shared consumer and changed current test', () {
    final shared = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/shared.dart')],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(shared.packages['packages/core'], [
      'test/shared_one_test.dart',
      'test/shared_two_test.dart',
    ]);

    final changedTest = selectChangedTests(
      changes: [
        const ChangedFile.modified('packages/core/test/unrelated_test.dart'),
      ],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(changedTest.packages, {
      'packages/core': ['test/unrelated_test.dart'],
    });

    final helperSources = {
      ..._sources,
      'packages/core/test/test_helper.dart': 'class TestHelper {}',
      'packages/core/test/behavior_test.dart':
          '''import 'test_helper.dart';\nvoid main() {}''',
    };
    final changedHelper = selectChangedTests(
      changes: [
        const ChangedFile.modified('packages/core/test/test_helper.dart'),
      ],
      headSources: helperSources,
      baseSources: helperSources,
      packageRoots: _roots,
    );
    expect(changedHelper.packages, {
      'packages/core': ['test/behavior_test.dart'],
    });
  });

  test(
    'uses marker scope for Serverpod package with nonstandard root/name',
    () {
      const sources = <String, String>{
        'services/custom-root/lib/leaf.dart': 'class Leaf {}',
        'services/custom-root/test/features/feature_test.dart':
            '''import 'package:odd_name/leaf.dart';\nvoid main() {}''',
        'services/custom-root/test/unit_test.dart':
            '''import 'package:odd_name/leaf.dart';\nvoid main() {}''',
        'services/custom-root/test/integration/test_tools/'
                'serverpod_test_tools.dart':
            'class ServerpodMarker {}',
      };
      final result = selectChangedTests(
        changes: [
          const ChangedFile.modified('services/custom-root/lib/leaf.dart'),
        ],
        headSources: sources,
        baseSources: sources,
        packageRoots: const {'odd_name': 'services/custom-root'},
        serverpodPackageRoots: const {'services/custom-root'},
      );

      expect(result.packages, {
        'services/custom-root': ['test/features/feature_test.dart'],
      });
    },
  );

  test('docs-only and multiple changes are empty or sorted unions', () {
    final docs = selectChangedTests(
      changes: [const ChangedFile.modified('README.md')],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(docs.mode, SelectionMode.none);

    final multiple = selectChangedTests(
      changes: [
        const ChangedFile.modified('packages/core/lib/shared.dart'),
        const ChangedFile.modified('packages/core/lib/leaf.dart'),
        const ChangedFile.modified('packages/core/lib/shared.dart'),
      ],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(multiple.packages['packages/core'], [
      'test/behavior_test.dart',
      'test/shared_one_test.dart',
      'test/shared_two_test.dart',
      'test/transitive_behavior_test.dart',
    ]);
  });

  test('conditional branches, deletes, and renames remain conservative', () {
    final conditionalSources = {
      ..._sources,
      'packages/core/lib/conditional.dart':
          '''import 'leaf.dart' if (dart.library.io) 'leaf_io.dart';\n''',
      'packages/core/lib/leaf_io.dart': 'class LeafIo {}',
      'packages/core/test/conditional_test.dart':
          '''import 'package:core/conditional.dart';\nvoid main() {}''',
    };
    final conditional = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/leaf.dart')],
      headSources: conditionalSources,
      baseSources: conditionalSources,
      packageRoots: _roots,
    );
    expect(
      conditional.packages['packages/core'],
      contains('test/conditional_test.dart'),
    );

    final deletedHead = Map<String, String>.from(_sources)
      ..remove('packages/core/lib/leaf.dart');
    final deleted = selectChangedTests(
      changes: [const ChangedFile.deleted('packages/core/lib/leaf.dart')],
      headSources: deletedHead,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(deleted.mode, SelectionMode.full);

    final renamedHead = Map<String, String>.from(_sources)
      ..remove('packages/core/lib/leaf.dart')
      ..['packages/core/lib/renamed_leaf.dart'] = 'class Leaf {}';
    final renamed = selectChangedTests(
      changes: [
        const ChangedFile.renamed(
          oldPath: 'packages/core/lib/leaf.dart',
          newPath: 'packages/core/lib/renamed_leaf.dart',
        ),
      ],
      headSources: renamedHead,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(renamed.mode, SelectionMode.full);
  });

  test('known opaque runtime marker forces full for production change', () {
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/leaf.dart')],
      headSources: {
        ..._sources,
        'packages/core/lib/runtime.dart': '''import 'dart:ffi';''',
      },
      baseSources: _sources,
      packageRoots: _roots,
    );

    expect(result.mode, SelectionMode.full);
  });

  test('base-only opaque marker covers deleted production change', () {
    final headSources = Map<String, String>.from(_sources)
      ..remove('packages/core/lib/leaf.dart');
    final baseSources = {
      ..._sources,
      'packages/core/lib/runtime.dart': '''import 'dart:mirrors';''',
    };
    final result = selectChangedTests(
      changes: [const ChangedFile.deleted('packages/core/lib/leaf.dart')],
      headSources: headSources,
      baseSources: baseSources,
      packageRoots: _roots,
    );

    expect(result.mode, SelectionMode.full);
  });

  test('head graph does not resolve against base-only files', () {
    final headSources = Map<String, String>.from(_sources)
      ..remove('packages/core/lib/leaf.dart')
      ..['packages/core/lib/changed.dart'] = 'class Changed {}';
    final result = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/changed.dart')],
      headSources: headSources,
      baseSources: _sources,
      packageRoots: _roots,
    );

    expect(result.mode, SelectionMode.full);
  });

  test('graph failures and global paths fail closed', () {
    final unresolved = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/bad.dart')],
      headSources: {
        ..._sources,
        'packages/core/lib/bad.dart': '''import 'package:core/missing.dart';''',
      },
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(unresolved.mode, SelectionMode.full);

    final parseFailure = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/bad.dart')],
      headSources: {..._sources, 'packages/core/lib/bad.dart': 'class {'},
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(parseFailure.mode, SelectionMode.full);

    final packageEscape = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/escape.dart')],
      headSources: {
        ..._sources,
        'packages/core/lib/escape.dart':
            '''import 'package:core/../../ui/lib/widget.dart';''',
      },
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(packageEscape.mode, SelectionMode.full);

    final generated = selectChangedTests(
      changes: [const ChangedFile.modified('packages/core/lib/value.g.dart')],
      headSources: _sources,
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(generated.mode, SelectionMode.full);
  });

  test('source with no current test consumer returns none', () {
    final result = selectChangedTests(
      changes: [
        const ChangedFile.modified('packages/core/lib/no_consumer.dart'),
      ],
      headSources: {
        ..._sources,
        'packages/core/lib/no_consumer.dart': 'class NoConsumer {}',
      },
      baseSources: _sources,
      packageRoots: _roots,
    );
    expect(result.mode, SelectionMode.none);
  });
  test('manifest round trips and rejects malformed modes', () {
    final result = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/behavior_test.dart'],
      },
      reason: 'reverse import impact',
    );
    expect(SelectionResult.fromJson(result.toJson()).packages, result.packages);
    expect(
      () => SelectionResult.fromJson({'mode': 'wat', 'reason': 'bad'}),
      throwsFormatException,
    );
  });

  test(
    'matrix normalizes shard package and caps shards by test count',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final selection = SelectionResult(
        mode: .affected,
        packages: {
          'packages/core': [
            'test/behavior_test.dart',
            'test/features/example_test.dart',
          ],
        },
        reason: 'test',
      );

      final matrix = await buildTestMatrix(
        selection,
        rootPath: root.path,
        shardPackage: r'packages\core',
        shardCount: 3,
      );

      expect(matrix, {
        'include': [
          {
            'package': 'packages/core',
            'shardIndex': 0,
            'totalShards': 2,
            'artifact': 'packages-core-0',
            'shardMode': 'fixed',
            'paths': <String>[],
          },
          {
            'package': 'packages/core',
            'shardIndex': 1,
            'totalShards': 2,
            'artifact': 'packages-core-1',
            'shardMode': 'fixed',
            'paths': <String>[],
          },
        ],
      });
    },
  );

  test('matrix emits no rows for no affected tests', () async {
    final matrix = await buildTestMatrix(
      .new(mode: .none, packages: const {}, reason: 'docs'),
      rootPath: Directory.current.path,
      shardPackage: 'apps/auravibes_app',
      shardCount: 3,
    );

    expect(matrix, const {'include': <Object>[]});
  });

  test(
    'matrix enumerates full suites without sharding other packages',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));

      final matrix = await buildTestMatrix(
        .new(mode: .full, packages: const {}, reason: 'global'),
        rootPath: root.path,
        shardPackage: 'apps/auravibes_app',
        shardCount: 3,
      );

      expect(matrix, {
        'include': [
          {
            'package': 'packages/core',
            'shardIndex': 0,
            'totalShards': 1,
            'artifact': 'packages-core-0',
            'shardMode': 'fixed',
            'paths': <String>[],
          },
        ],
      });
    },
  );

  test('matrix balances timed paths deterministically', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    final matrix = await buildTestMatrix(
      .new(
        mode: .affected,
        packages: {
          'packages/core': [
            'test/behavior_test.dart',
            'test/features/example_test.dart',
          ],
        },
        reason: 'test',
      ),
      rootPath: root.path,
      shardPackage: 'packages/core',
      shardCount: 2,
      timings: .new(
        generatedAt: DateTime.now().toUtc(),
        sourceSha: 'sha',
        packages: {
          'packages/core': {
            'test/behavior_test.dart': const .new(
              durationMs: 100,
              sampleCount: 1,
            ),
            'test/features/example_test.dart': const .new(
              durationMs: 1000,
              sampleCount: 1,
            ),
          },
        },
      ),
    );

    expect(matrix['include'], [
      {
        'package': 'packages/core',
        'shardIndex': 0,
        'totalShards': 2,
        'artifact': 'packages-core-0',
        'shardMode': 'timed',
        'paths': ['test/features/example_test.dart'],
      },
      {
        'package': 'packages/core',
        'shardIndex': 1,
        'totalShards': 2,
        'artifact': 'packages-core-1',
        'shardMode': 'timed',
        'paths': ['test/behavior_test.dart'],
      },
    ]);
  });

  test('timing reports map test events to package-relative paths', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    final path = Uri.file('${root.path}/packages/core/test/behavior_test.dart')
        .toString();
    final timings = mergeTimingReports(
      [
        [
          _timingReport(path, id: 1, start: 10, end: 45),
          _timingReport(path, id: 2, start: 50, end: 110),
        ].join('\n'),
        _timingReport(path, id: 3, start: 100, end: 160),
      ],
      packageRoots: {'packages/core': '${root.path}/packages/core'},
    );

    final timing = timings['packages/core']?['test/behavior_test.dart'];
    expect(timing?.durationMs, 78);
    expect(timing?.sampleCount, 2);
  });

  test('timing database rejects malformed data and expires after 30 days', () {
    expect(
      () => TestTimingDatabase.fromJson(const {
        'schemaVersion': 2,
        'generatedAt': '2026-01-01T00:00:00Z',
        'sourceSha': 'sha',
        'packages': <String, Object?>{},
      }),
      throwsFormatException,
    );
    final stale = TestTimingDatabase(
      generatedAt: DateTime.now().toUtc().subtract(const Duration(days: 31)),
      sourceSha: 'sha',
      packages: const <String, Map<String, TestTiming>>{},
    );

    expect(stale.isFresh, isFalse);
  });

  test(
    'runner accepts explicit timed paths without built-in shard flags',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      var capturedArguments = <String>[];
      final code = await runSelectedTests(
        .new(
          mode: .affected,
          packages: {
            'packages/core': [
              'test/behavior_test.dart',
              'test/features/example_test.dart',
            ],
          },
          reason: 'test',
        ),
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              capturedArguments = arguments;

              return 0;
            },
        packageRoot: 'packages/core',
        testPaths: ['test/features/example_test.dart'],
        timingsDir: root.path,
      );

      expect(code, 0);
      expect(capturedArguments, contains('test/features/example_test.dart'));
      expect(
        capturedArguments,
        contains(
          predicate<String>(
            (argument) => argument.startsWith('--file-reporter=json:'),
          ),
        ),
      );
      expect(capturedArguments, isNot(contains('--total-shards=2')));
      expect(capturedArguments, isNot(contains('--shard-index=1')));
      final command = jsonDecode(
        await File('${root.path}/command-packages-core.json').readAsString(),
      );
      expect(command, {
        'package': 'packages/core',
        'tool': 'dart',
        'arguments': capturedArguments,
      });
    },
  );

  if (!Platform.isWindows) {
    test('runner streams test output before the process exits', () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final executable = File('${root.path}/.fvm/flutter_sdk/bin/dart');
      final _ = await executable.parent.create(recursive: true);
      final _ = await executable.writeAsString(
        '#!/bin/sh\nprintf "fixture-ready\\n"\nread -r reply\n',
      );
      final chmod = await Process.run('chmod', ['+x', executable.path]);
      expect(chmod.exitCode, 0);
      final harness = File('${root.path}/runner.dart');
      final selector = Uri.file(
        '${Directory.current.path}/tool/changed_test_selector.dart',
      );
      final _ = await harness.writeAsString('''
import '$selector';
Future<void> main() async {
  final code = await runSelectedTests(
    SelectionResult(mode: SelectionMode.affected, packages: {
      'packages/core': ['test/behavior_test.dart'],
    }, reason: 'test'),
    rootPath: '${root.path}',
    onDiagnostic: (_) {},
  );
  if (code != 0) throw StateError('test process failed');
}
''');
      final process = await Process.start(Platform.resolvedExecutable, [
        '--packages=${Directory.current.path}/.dart_tool/package_config.json',
        harness.path,
      ]);
      addTearDown(process.kill);
      final stderrFuture = process.stderr.transform(utf8.decoder).join();
      final _ = await process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere((line) => line == 'fixture-ready')
          .timeout(const Duration(seconds: 20));
      process.stdin.writeln('continue');
      final _ = await process.stdin.flush();
      final exitCode = await process.exitCode.timeout(
        const Duration(seconds: 20),
      );
      expect(exitCode, 0, reason: await stderrFuture);
    });
  }

  test('runner dry-run returns package-scoped planned commands', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    final diagnostics = <String>[];
    final planned = <String>[];
    final code = await runSelectedTests(
      .new(
        mode: .affected,
        packages: {
          'packages/core': ['test/behavior_test.dart'],
        },
        reason: 'test',
      ),
      rootPath: root.path,
      onDiagnostic: diagnostics.add,
      onPlannedCommand:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) {
            planned.add(
              '$executable ${arguments.join(' ')} @ $workingDirectory',
            );
          },
      dryRun: true,
    );

    expect(code, 0);
    expect(diagnostics.single, contains('packageRoot=packages/core'));
    expect(planned.single, contains('test/behavior_test.dart'));
    expect(planned.single, contains('${root.path}/packages/core'));
  });

  test('runner validates paths before launching', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    final selection = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['../outside.dart'],
      },
      reason: 'test',
    );
    var launches = 0;
    final code = await runSelectedTests(
      selection,
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            launches++;

            return 0;
          },
    );
    expect(code, isNonZero);
    expect(
      await runSelectedTests(
        .new(
          mode: .affected,
          packages: {
            'packages/core': ['test/test_helper.dart'],
          },
          reason: 'test',
        ),
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              launches++;

              return 0;
            },
      ),
      isNonZero,
    );
    expect(launches, 0);
  });

  test('runner reports process launch failures with command context', () async {
    final root = await _runnerFixture(flutter: true);
    addTearDown(() => root.delete(recursive: true));
    final selection = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/behavior_test.dart'],
      },
      reason: 'test',
    );
    final diagnostics = <String>[];
    var capturedExecutable = '';
    var capturedArguments = <String>[];
    var capturedWorkingDirectory = '';
    final code = await runSelectedTests(
      selection,
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            capturedExecutable = executable;
            capturedArguments = arguments;
            capturedWorkingDirectory = workingDirectory;
            throw StateError('process launch failed');
          },
      onDiagnostic: diagnostics.add,
    );

    final diagnostic = diagnostics.join('\n');
    expect(code, isNot(0));
    expect(capturedExecutable, isNotEmpty);
    expect(capturedArguments, isNotEmpty);
    expect(
      capturedWorkingDirectory,
      Directory('${root.path}/packages/core').path,
    );
    expect(diagnostic, contains('packageRoot=packages/core'));
    expect(diagnostic, contains('workingDirectory=$capturedWorkingDirectory'));
    expect(diagnostic, contains('executable=$capturedExecutable'));
    expect(diagnostic, contains('arguments=${jsonEncode(capturedArguments)}'));
    expect(diagnostic, contains('process launch failed'));
    expect(diagnostic, contains('stackTrace:'));
  });

  test('full runner excludes helper files from explicit test paths', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    var capturedArguments = <String>[];

    final code = await runSelectedTests(
      .new(mode: .full, packages: const {}, reason: 'global'),
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            capturedArguments = arguments;

            return 0;
          },
    );

    expect(code, 0);
    expect(capturedArguments, contains('test/behavior_test.dart'));
    expect(capturedArguments, isNot(contains('test/test_helper.dart')));
  });

  test('runner selects Flutter command and propagates failure', () async {
    final root = await _runnerFixture(flutter: true);
    addTearDown(() => root.delete(recursive: true));
    final selection = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/behavior_test.dart'],
      },
      reason: 'test',
    );
    var capturedArguments = <String>[];
    final code = await runSelectedTests(
      selection,
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            capturedArguments = arguments;
            expect(executable, 'flutter');

            return 7;
          },
      totalShards: 2,
      shardIndex: 1,
      coverage: true,
      timingsDir: root.path,
    );
    expect(code, 7);
    expect(
      capturedArguments,
      containsAllInOrder([
        'test',
        '--exclude-tags=integration,golden',
        '--concurrency=1',
        '--timeout=30s',
        '--reporter=failures-only',
      ]),
    );
    final command = jsonDecode(
      await File('${root.path}/command-packages-core.json').readAsString(),
    );
    expect(command, {
      'package': 'packages/core',
      'tool': 'flutter',
      'arguments': capturedArguments,
    });
    expect(
      capturedArguments,
      containsAll(['--coverage', '--total-shards=2', '--shard-index=1']),
    );
  });

  test(
    'runner uses the workspace FVM Flutter executable when present',
    () async {
      final root = await _runnerFixture(flutter: true);
      addTearDown(() => root.delete(recursive: true));
      final bin = await Directory('${root.path}/.fvm/flutter_sdk/bin')
          .create(recursive: true);
      final flutter = await File('${bin.path}/flutter').create();
      String? capturedExecutable;

      final code = await runSelectedTests(
        .new(
          mode: .affected,
          packages: {
            'packages/core': ['test/behavior_test.dart'],
          },
          reason: 'test',
        ),
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              capturedExecutable = executable;

              return 0;
            },
      );

      expect(code, 0);
      expect(capturedExecutable, flutter.path);
    },
  );

  test(
    'coverage runner uses the workspace FVM Dart executable when present',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final bin = await Directory('${root.path}/.fvm/flutter_sdk/bin')
          .create(recursive: true);
      final dart = await File('${bin.path}/dart').create();
      final executables = <String>[];

      final code = await runSelectedTests(
        .new(
          mode: .affected,
          packages: {
            'packages/core': ['test/behavior_test.dart'],
          },
          reason: 'test',
        ),
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              executables.add(executable);

              return 0;
            },
        coverage: true,
      );

      expect(code, 0);
      expect(executables, [dart.path, dart.path]);
    },
  );

  test(
    'runner filters to one package, shards, and propagates coverage failure',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final selection = SelectionResult(
        mode: .affected,
        packages: {
          'packages/core': ['test/behavior_test.dart'],
        },
        reason: 'test',
      );
      final commands = <List<String>>[];
      final code = await runSelectedTests(
        selection,
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              commands.add(arguments);
              expect(executable, 'dart');
              expect(workingDirectory, endsWith('packages/core'));

              return arguments.contains('coverage:format_coverage') ? 9 : 0;
            },
        packageRoot: 'packages/core',
        totalShards: 2,
        shardIndex: 1,
        coverage: true,
      );

      expect(code, 9);
      expect(
        commands.firstOrNull,
        containsAll([
          '--coverage=coverage',
          '--total-shards=2',
          '--shard-index=1',
        ]),
      );
      expect(commands.last, containsAll(['run', 'coverage:format_coverage']));
    },
  );

  test(
    'runner rejects an unselected package and invalid shard before launch',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final selection = SelectionResult(
        mode: .affected,
        packages: {
          'packages/core': ['test/behavior_test.dart'],
        },
        reason: 'test',
      );
      var launches = 0;
      Future<int> launcher({
        required String executable,
        required List<String> arguments,
        required String workingDirectory,
      }) async {
        expect(executable, 'dart');
        expect(arguments, isEmpty);
        expect(workingDirectory, endsWith('packages/core'));
        launches++;

        return 0;
      }

      expect(
        await runSelectedTests(
          selection,
          rootPath: root.path,
          launcher: launcher,
          packageRoot: 'packages/missing',
        ),
        isNonZero,
      );
      expect(
        await runSelectedTests(
          selection,
          rootPath: root.path,
          launcher: launcher,
          totalShards: 2,
          shardIndex: 2,
        ),
        isNonZero,
      );
      expect(launches, 0);
    },
  );

  test(
    'runner rejects sharding multiple selected packages before launching',
    () async {
      final root = await _runnerFixture();
      addTearDown(() => root.delete(recursive: true));
      final other = Directory('${root.path}/packages/other');
      final _ = await Directory('${other.path}/test').create(recursive: true);
      final _ = await File('${root.path}/pubspec.yaml').writeAsString('''
name: fixture
workspace:
  - packages/core
  - packages/other
''');
      final _ = await File('${other.path}/pubspec.yaml').writeAsString('''
name: other
''');
      final _ = await File('${other.path}/test/other_test.dart')
          .writeAsString('void main() {}');
      var launches = 0;

      final code = await runSelectedTests(
        .new(
          mode: .affected,
          packages: {
            'packages/core': ['test/behavior_test.dart'],
            'packages/other': ['test/other_test.dart'],
          },
          reason: 'test',
        ),
        rootPath: root.path,
        launcher:
            ({
              required executable,
              required arguments,
              required workingDirectory,
            }) async {
              launches++;

              return 0;
            },
        totalShards: 2,
        shardIndex: 0,
      );

      expect(code, isNonZero);
      expect(launches, 0);
    },
  );

  test('reports package progress during selected test runs', () async {
    final root = await _runnerFixture();
    addTearDown(() => root.delete(recursive: true));
    final selection = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/features/example_test.dart'],
      },
      reason: 'test',
    );
    final progress = <String>[];
    final code = await runSelectedTests(
      selection,
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            await Future<void>.delayed(const Duration(milliseconds: 30));

            return 0;
          },
      onProgress: progress.add,
      progressInterval: const Duration(milliseconds: 5),
    );

    expect(code, 0);
    expect(progress.firstOrNull, 'Starting tests for packages/core (1/1).');
    expect(
      progress,
      contains(
        startsWith('Tests still running for packages/core (1/1); elapsed '),
      ),
    );
    expect(
      progress.last,
      matches(
        RegExp(
          r'^Finished tests for packages/core \(1/1\); elapsed .+; exit code 0\.$',
        ),
      ),
    );
  });

  test('Serverpod runner limits paths to supported subtrees', () async {
    final root = await _runnerFixture(serverpod: true);
    addTearDown(() => root.delete(recursive: true));
    final selection = SelectionResult(
      mode: .affected,
      packages: {
        'packages/core': ['test/features/example_test.dart'],
      },
      reason: 'test',
    );
    var capturedArguments = <String>[];
    final code = await runSelectedTests(
      selection,
      rootPath: root.path,
      launcher:
          ({
            required executable,
            required arguments,
            required workingDirectory,
          }) async {
            capturedArguments = arguments;

            return 0;
          },
    );
    expect(code, 0);
    expect(capturedArguments, contains('test/features/example_test.dart'));
    expect(capturedArguments.skip(2), isNot(contains('test')));
  });
}

Future<Directory> _runnerFixture({
  bool flutter = false,
  bool serverpod = false,
}) async {
  final root = await Directory.systemTemp.createTemp('changed-selector-');
  final package = Directory('${root.path}/packages/core');
  final _ = await Directory('${package.path}/test/features')
      .create(recursive: true);
  final _ = await File('${root.path}/pubspec.yaml').writeAsString('''
name: fixture
workspace:
  - packages/core
''');
  final _ = await File('${package.path}/pubspec.yaml').writeAsString('''
name: core
dependencies:
${flutter ? '  flutter:\n    sdk: flutter\n' : ''}
''');
  final _ = await File('${package.path}/test/behavior_test.dart')
      .writeAsString('void main() {}');
  final _ = await File('${package.path}/test/features/example_test.dart')
      .writeAsString('void main() {}');
  final _ = await File('${package.path}/test/test_helper.dart')
      .writeAsString('class TestHelper {}');
  if (serverpod) {
    final _ = await File(
      '${package.path}/test/integration/test_tools/serverpod_test_tools.dart',
    ).create(recursive: true);
  }

  return root;
}

Future<String> _git(Directory root, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: root.path,
  );
  expect(result.exitCode, 0, reason: result.stderr.toString());

  return result.stdout.toString().trim();
}

String _timingReport(
  String path, {
  required int id,
  required int start,
  required int end,
}) {
  return [
    jsonEncode({
      'type': 'testStart',
      'time': start,
      'test': {'id': id, 'root_url': path},
    }),
    jsonEncode({'type': 'testDone', 'time': end, 'testID': id}),
  ].join('\n');
}

const _roots = <String, String>{'core': 'packages/core', 'ui': 'packages/ui'};

const _sources = <String, String>{
  'packages/core/lib/leaf.dart': 'class Leaf {}',
  'packages/core/lib/transitive.dart':
      '''import 'leaf.dart';\nclass Transitive {}''',
  'packages/core/lib/shared.dart': 'class Shared {}',
  'packages/core/test/behavior_test.dart':
      '''import 'package:core/leaf.dart';\nvoid main() {}''',
  'packages/core/test/transitive_behavior_test.dart':
      '''import 'package:core/transitive.dart';\nvoid main() {}''',
  'packages/core/test/shared_one_test.dart':
      '''import 'package:core/shared.dart';\nvoid main() {}''',
  'packages/core/test/shared_two_test.dart':
      '''import 'package:core/shared.dart';\nvoid main() {}''',
  'packages/core/test/unrelated_test.dart': 'void main() {}',
  'packages/ui/lib/widget.dart':
      '''import 'package:core/leaf.dart';\nclass Widget {}''',
  'packages/ui/test/widget_render_test.dart':
      '''import 'package:ui/widget.dart';\nvoid main() {}''',
};
