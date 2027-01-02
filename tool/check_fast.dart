import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

import 'dcl_analyze.dart' show dclTargetDirectories;
import 'validate_changed_dart.dart' show changedDartFiles;

const _generatedServerpodHeader =
    '/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */';

/// Sorts imports and formats, in place, Dart files changed since `origin/main`,
/// then reports their DCL findings.
Future<void> main() async {
  final rootResult = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  if (rootResult.exitCode != 0) {
    stderr.write(rootResult.stderr);
    exitCode = rootResult.exitCode;

    return;
  }
  final root = Directory((rootResult.stdout as String).trim());
  final mergeBase = Process.runSync('git', [
    'merge-base',
    'origin/main',
    'HEAD',
  ], workingDirectory: root.path);
  final base = mergeBase.exitCode == 0
      ? (mergeBase.stdout as String).trim()
      : 'HEAD';
  final paths = [
    for (final path in changedDartFiles(root, base: base))
      if (!path.startsWith('tool/vendor/') &&
          !path.endsWith('.g.dart') &&
          !path.endsWith('.freezed.dart') &&
          !File('${root.path}/$path')
              .readAsStringSync()
              .startsWith(_generatedServerpodHeader))
        path,
  ];
  if (paths.isEmpty) {
    stdout.writeln('No changed Dart files.');

    return;
  }

  for (final path in paths) {
    final file = File('${root.path}/$path');
    final source = file.readAsStringSync();
    final sorted = sortImportDirectives(source);
    if (sorted != source) file.writeAsStringSync(sorted);
  }
  Future<int> dart(List<String> arguments) async {
    final process = await Process.start(
      Platform.resolvedExecutable,
      arguments,
      workingDirectory: root.path,
      mode: .inheritStdio,
    );

    return await process.exitCode;
  }

  exitCode = await dart(['format', '--line-length', '80', ...paths]);

  // Report only: `dart_code_linter:metrics fix` can corrupt the code it
  // reorders (an extra `)` after an argument that is itself a call).
  final dclPaths = [
    for (final path in paths)
      if (dclTargetDirectories.any((root) => path.startsWith('$root/'))) path,
  ];
  if (exitCode == 0 && dclPaths.isNotEmpty) {
    exitCode = await dart(['run', 'tool/dcl_analyze.dart', ...dclPaths]);
  }
}

/// Orders imports as `check_workspace_import_sorting.dart` expects: `dart:`,
/// then `package:`, then relative, each alphabetical. Returns [source]
/// unchanged when other directives sit between imports or it does not parse.
String sortImportDirectives(String source) {
  final parsed = parseString(content: source, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) return source;
  final directives = parsed.unit.directives;
  final imports = directives.whereType<ImportDirective>().toList();
  if (imports.isEmpty) return source;
  final first = directives.indexOf(imports.first);
  if (directives.indexOf(imports.last) - first != imports.length - 1) {
    return source;
  }

  // A trailing comment belongs to its import, so take the rest of the line.
  final ends = [
    for (final directive in imports)
      switch (source.indexOf('\n', directive.end)) {
        -1 => source.length,
        final newline => newline,
      },
  ];
  // Comments above the first import are a file header and stay where they are.
  final starts = [
    imports.first.offset,
    for (var index = 1; index < imports.length; index++)
      _startOf(imports[index], after: ends[index - 1]),
  ];
  final blocks =
      [
        for (var index = 0; index < imports.length; index++)
          (
            group: _importGroup(imports[index].uri.stringValue),
            key: _slice(
              source,
              imports[index].offset,
              imports[index].end,
            ).replaceAll(RegExp(r'\s+'), ' '),
            text: _slice(source, starts[index], ends[index]),
          ),
      ]..sort(
        (left, right) => left.group == right.group
            ? left.key.compareTo(right.key)
            : left.group.compareTo(right.group),
      );
  final region = [
    for (var index = 0; index < blocks.length; index++) ...[
      if (index > 0 && blocks[index].group != blocks[index - 1].group) '',
      blocks[index].text,
    ],
  ].join('\n');

  return source.replaceRange(starts.first, ends.last, region);
}

// Starts at the directive's own comments, not the previous trailing comment.
int _startOf(ImportDirective directive, {required int after}) {
  Token? comment = directive.beginToken.precedingComments;
  while (comment != null && comment.offset < after) {
    comment = comment.next;
  }

  return comment?.offset ?? directive.offset;
}

int _importGroup(String? uri) {
  if (uri?.startsWith('dart:') ?? false) return 0;

  return (uri?.startsWith('package:') ?? false) ? 1 : 2;
}

// Analyzer offsets are UTF-16 code-unit offsets.
String _slice(String source, int start, int end) =>
    String.fromCharCodes(source.codeUnits.getRange(start, end));
