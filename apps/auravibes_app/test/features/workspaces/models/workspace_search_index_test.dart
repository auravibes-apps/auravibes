import 'package:auravibes_app/features/workspaces/models/workspace_search_index.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../benchmark/workspace_search_benchmark.dart';

void main() {
  group('WorkspaceSearchBenchmark', () {
    test('runs against a compact synthetic catalog', () {
      expect(
        () => const WorkspaceSearchBenchmark(
          catalogSizes: [4],
          sampleCount: 1,
        ).run(),
        returnsNormally,
      );
    });
  });

  group('WorkspaceSearchIndex', () {
    test('folds ASCII case and strips marks after an ASCII prefix', () {
      final ascii = String.fromCharCodes(List.generate(128, (i) => i));
      expect(WorkspaceSearchIndex.normalize(ascii), ascii.toLowerCase());
      final acute = String.fromCharCode(0x301);
      expect(WorkspaceSearchIndex.normalize('CAFE$acute'), 'cafe');
    });

    test('folds accents and compatibility characters for matching', () {
      final eAcute = String.fromCharCode(0xe9);
      final ligatureFl = String.fromCharCode(0xfb02);
      final cafe = _SearchItem('cafe', 'Caf$eAcute Local');
      final flower = _SearchItem('flower', '${ligatureFl}ower Garden');
      final index = _index([cafe, flower]);

      expect(
        index.matching(WorkspaceSearchIndex.normalize('cafe')).map(_name),
        ['Caf$eAcute Local'],
      );
      expect(
        index.matching(WorkspaceSearchIndex.normalize('flower')).map(_name),
        ['${ligatureFl}ower Garden'],
      );
    });

    test('rebuilds after a workspace is renamed', () {
      final eAcute = String.fromCharCode(0xe9);
      final workspace = _SearchItem('workspace', 'Caf$eAcute Local');
      var index = _index([workspace]);
      expect(
        index.matching(WorkspaceSearchIndex.normalize('cafe')),
        hasLength(1),
      );

      workspace.name = 'Bakery Local';
      expect(index.hasSameItems([workspace]), isFalse);
      index = _index([workspace]);

      expect(index.matching(WorkspaceSearchIndex.normalize('cafe')), isEmpty);
      expect(
        index.matching(WorkspaceSearchIndex.normalize('bakery')),
        hasLength(1),
      );
    });

    test(
      'rebuilds after deletion, membership change, or newly loaded results',
      () {
        final first = _SearchItem('first', 'Alpha Local');
        final second = _SearchItem('second', 'Beta Cloud');
        final original = _index([first, second]);

        expect(original.hasSameItems([first]), isFalse);
        expect(
          original.hasSameItems([first, second, _SearchItem('third', 'Gamma')]),
          isFalse,
        );

        final loaded = _SearchItem('third', 'Gamma Local');
        final refreshed = _index([first, second, loaded]);
        expect(
          refreshed
              .matching(WorkspaceSearchIndex.normalize('gamma'))
              .single
              .item,
          loaded,
        );
      },
    );

    test('applies sort changes to the current filtered workspace set', () {
      final zeta = _SearchItem('zeta', 'Workspace');
      final alpha = _SearchItem('alpha', 'Workspace');
      final middle = _SearchItem('middle', 'Workspace');
      final index = _index([zeta, middle, alpha]);

      expect(index.search('workspace').map((entry) => entry.stableId), [
        'alpha',
        'middle',
        'zeta',
      ]);
      expect(
        index
            .search('workspace', descending: true)
            .map((entry) => entry.stableId),
        ['zeta', 'middle', 'alpha'],
      );
      expect(index.hasSameItems([zeta, middle, alpha]), isTrue);
    });
  });
}

WorkspaceSearchIndex<_SearchItem> _index(Iterable<_SearchItem> items) =>
    WorkspaceSearchIndex(
      items,
      nameOf: (item) => item.name,
      idOf: (item) => item.id,
    );

String _name(WorkspaceSearchEntry<_SearchItem> entry) => entry.item.name;

class _SearchItem(final String id, String name) {
  String name = name;
}
