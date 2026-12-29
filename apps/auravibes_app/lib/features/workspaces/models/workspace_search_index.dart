import 'package:unorm_dart/unorm_dart.dart';

final _combiningMarks = RegExp(r'\p{M}', unicode: true);

/// A workspace-name snapshot that reuses normalized names across searches.
class WorkspaceSearchIndex<T>(
  Iterable<T> items, {
  required String Function(T) nameOf,
  required String Function(T) idOf,
}) {
  final String Function(T) _nameOf = nameOf;
  final String Function(T) _idOf = idOf;
  final List<WorkspaceSearchEntry<T>> _entries = .unmodifiable(
    <WorkspaceSearchEntry<T>>[
      for (final item in items)
        .new(item: item, name: nameOf(item), stableId: idOf(item)),
    ],
  );

  /// Folds accents and compatibility characters for workspace name matching.
  static String normalize(String value) {
    for (var i = 0; i < value.length; i++) {
      if (value.codeUnitAt(i) > 0x7f) {
        return nfkd(value).replaceAll(_combiningMarks, '').toLowerCase();
      }
    }

    return value.toLowerCase();
  }

  /// Returns whether [items] still match the exact snapshot indexed here.
  ///
  /// Name and ID comparisons also catch mutation in API-owned objects whose
  /// identity remains stable. Immutable workspace entities are cheap identity
  /// checks, while workspace membership and order are checked by iteration.
  bool hasSameItems(Iterable<T> items) {
    final iterator = items.iterator;
    for (final entry in _entries) {
      if (!iterator.moveNext()) return false;
      final item = iterator.current;
      if (!identical(entry.item, item) ||
          entry.sourceName != _nameOf(item) ||
          entry.stableId != _idOf(item)) {
        return false;
      }
    }

    return !iterator.moveNext();
  }

  /// Filters entries by a query already normalized with
  /// [WorkspaceSearchIndex.normalize].
  List<WorkspaceSearchEntry<T>> matching(String normalizedQuery) => [
    for (final entry in _entries)
      if (normalizedQuery.isEmpty ||
          entry.normalizedName.contains(normalizedQuery))
        entry,
  ];

  /// Filters and sorts using the names and stable IDs captured at construction.
  List<WorkspaceSearchEntry<T>> search(
    String normalizedQuery, {
    bool descending = false,
  }) {
    final matches = matching(normalizedQuery);
    _sort(matches, descending: descending);

    return matches;
  }

  /// Sorts a filtered set without normalizing names inside comparator calls.
  List<WorkspaceSearchEntry<T>> sort(
    Iterable<WorkspaceSearchEntry<T>> entries, {
    bool descending = false,
  }) {
    final sorted = List<WorkspaceSearchEntry<T>>.of(entries);
    _sort(sorted, descending: descending);

    return sorted;
  }

  void _sort(
    List<WorkspaceSearchEntry<T>> entries, {
    required bool descending,
  }) {
    entries.sort(
      (left, right) =>
          _compareWorkspaceSearchEntries(left, right, descending: descending),
    );
  }
}

int _compareWorkspaceSearchEntries<T>(
  WorkspaceSearchEntry<T> left,
  WorkspaceSearchEntry<T> right, {
  required bool descending,
}) {
  final nameComparison = left.sortName.compareTo(right.sortName);
  final comparison = nameComparison != 0
      ? nameComparison
      : left.stableId.compareTo(right.stableId);

  return descending ? -comparison : comparison;
}

/// An item plus the name keys calculated once when a search index is built.
class WorkspaceSearchEntry<T>({
  required final T item,
  required String name,
  required final String stableId,
}) {
  final String sourceName = name;
  final String normalizedName = WorkspaceSearchIndex.normalize(name);
  final String sortName = name.toLowerCase();
}
