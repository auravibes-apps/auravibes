import 'dart:convert';
import 'dart:io';

import 'package:html/parser.dart' as html;
// The pinned html tokenizer preserves tags discarded by DOM tree construction.
import 'package:html/src/token.dart';
import 'package:html/src/tokenizer.dart';

class _ImageTokenizer extends HtmlTokenizer {
  new(super.doc) : super(attributeSpans: true);

  final sources = <String>[];

  @override
  bool moveNext() {
    final result = super.moveNext();
    if (result && current is StartTagToken) {
      final tag = current as StartTagToken;
      if (tag.name == 'img') {
        for (final attribute in tag.attributeSpans ?? <TagAttribute>[]) {
          if (attribute.name == 'src' && attribute.value.isNotEmpty) {
            sources.add(attribute.value);
          }
        }
      }
    }
    return result;
  }
}

String _join(String base, String child) =>
    Uri.file(child.startsWith('/') ? child : '$base/$child')
        .normalizePath()
        .toFilePath();
String _parent(String path) => File(path).parent.path;
String _name(String path) => path.split(Platform.pathSeparator).last;
String _canonical(String path) {
  final absolute = File(path).absolute.uri.normalizePath().toFilePath();
  var existing = absolute;
  final suffix = <String>[];
  while (FileSystemEntity.typeSync(existing, followLinks: false) ==
      FileSystemEntityType.notFound) {
    final parent = _parent(existing);
    if (parent == existing) break;
    suffix.add(_name(existing));
    existing = parent;
  }
  try {
    existing = File(existing).resolveSymbolicLinksSync();
  } on FileSystemException {
    // Keep a broken symlink unresolved so it is reported as a missing target.
  }
  for (final part in suffix.reversed) {
    existing = _join(existing, part);
  }
  return existing;
}

bool inside(String path, String root, String separator) =>
    path == root ||
    path.startsWith(root.endsWith(separator) ? root : '$root$separator');
Iterable<File> _files(String path) sync* {
  final dir = Directory(path);
  if (!dir.existsSync()) return;
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File) yield entity;
  }
}

bool _escaped(String text, int index) {
  var count = 0;
  var current = index;
  while (--current >= 0 && text[current] == r'\') {
    count++;
  }
  return count.isOdd;
}

String _unescape(String text) => text.replaceAllMapped(
  RegExp(r'''\\([!"#$%&'()*+,\-./:;<=>?@\[\]\\^_`{|}~])'''),
  (m) => m[1]!,
);

String _withoutCode(String text) {
  final lines = <String>[];
  String? fence;
  var fenceLength = 0;
  var fenceIndent = 0;
  final listIndents = <int>[];
  final openTags = <String>[];
  var htmlBuffer = '';
  const voidTags = {
    'area',
    'base',
    'br',
    'col',
    'embed',
    'hr',
    'img',
    'input',
    'link',
    'meta',
    'param',
    'source',
    'track',
    'wbr',
  };
  for (final line in const LineSplitter().convert(text)) {
    final prefix = RegExp(r'^[ \t]*').firstMatch(line)![0]!;
    final indent = prefix.replaceAll('\t', '    ').length;
    if (fence != null) {
      final marker = RegExp(r'^[ \t]*(`{3,}|~{3,})[ \t]*$').firstMatch(line);
      if (marker != null &&
          indent >= fenceIndent &&
          indent - fenceIndent <= 3 &&
          marker[1]![0] == fence &&
          marker[1]!.length >= fenceLength) {
        fence = null;
      }
      lines.add('');
      continue;
    }
    if (line.trim().isEmpty) {
      lines.add('');
      openTags.clear();
      htmlBuffer = '';
      continue;
    }
    while (listIndents.isNotEmpty && indent < listIndents.last) {
      listIndents.removeLast();
    }
    final contentIndent = listIndents.isEmpty ? 0 : listIndents.last;
    final inHtml = openTags.isNotEmpty || htmlBuffer.isNotEmpty;
    if (!inHtml) {
      final marker = RegExp(r'^([ \t]*)(`{3,}|~{3,})(.*)$').firstMatch(line);
      if (marker != null &&
          indent >= contentIndent &&
          indent - contentIndent <= 3) {
        fence = marker[2]![0];
        fenceLength = marker[2]!.length;
        fenceIndent = contentIndent;
        lines.add('');
        continue;
      }
      if (indent >= contentIndent + 4) {
        lines.add('');
        continue;
      }
    }
    final cleaned = line.replaceAll(RegExp(r'(`+).*?\1'), '');
    lines.add(cleaned);
    if (inHtml ||
        RegExp(r'</?[A-Za-z][A-Za-z0-9:-]*(?:[ \t\r\n]|/?>|$)')
            .hasMatch(cleaned)) {
      final html = htmlBuffer + cleaned;
      var consumed = 0;
      for (final tag in RegExp(
        r'<(/?)([A-Za-z][A-Za-z0-9:-]*)\b[^>]*>',
        dotAll: true,
      ).allMatches(html)) {
        consumed = tag.end;
        final name = tag[2]!.toLowerCase();
        if (tag[1] == '/') {
          final i = openTags.lastIndexOf(name);
          if (i >= 0) openTags.removeRange(i, openTags.length);
        } else if (!voidTags.contains(name) && !tag[0]!.endsWith('/>')) {
          openTags.add(name);
        }
      }
      final remaining = html.substring(consumed);
      final start = remaining.lastIndexOf('<');
      htmlBuffer = start >= 0 && !remaining.substring(start).contains('>')
          ? remaining.substring(start)
          : '';
    }
    if (!inHtml) {
      final item = RegExp(r'^([ \t]*)(?:[-+*]|\d{1,9}[.)])([ \t]+)')
          .firstMatch(line);
      if (item != null) {
        listIndents.add(item[0]!.replaceAll('\t', '    ').length);
      }
    }
  }
  return lines
      .join('\n')
      .replaceAll(RegExp(r'<!--.*?(?:-->|$)', dotAll: true), '');
}

Iterable<String> markdownLinks(String input) sync* {
  final text = _withoutCode(input);
  final brackets = <int>[];
  var i = 0;
  while (i < text.length) {
    if (text[i] == '[' && !_escaped(text, i)) {
      brackets.add(i++);
      continue;
    }
    if (text[i] != ']' || _escaped(text, i) || brackets.isEmpty) {
      i++;
      continue;
    }
    brackets.removeLast();
    if (i + 1 >= text.length || text[i + 1] != '(') {
      i++;
      continue;
    }
    i += 2;
    while (i < text.length && text[i].trim().isEmpty) {
      i++;
    }
    if (i == text.length) continue;
    if (text[i] == '<') {
      final start = ++i;
      while (i < text.length && (text[i] != '>' || _escaped(text, i))) {
        i++;
      }
      if (i < text.length) yield _unescape(text.substring(start, i++));
      continue;
    }
    final target = StringBuffer();
    var depth = 0;
    while (i < text.length) {
      final char = text[i];
      if (char == r'\' && i + 1 < text.length) {
        target.write(text.substring(i, i + 2));
        i += 2;
        continue;
      }
      if (char == '(') {
        depth++;
      } else if (char == ')') {
        if (depth == 0) break;
        depth--;
      }
      if (char.trim().isEmpty && depth == 0) break;
      target.write(char);
      i++;
    }
    if (target.isNotEmpty) yield _unescape(target.toString());
    if (i < text.length && text[i] == ')') i++;
  }
  final references = RegExp(
    r'^ {0,3}\[(?:\\.|[^\\\]])+\]:[ \t]*(?:\n[ \t]{0,3})?(<[^>\n]*>|(?:\\.|[^ \t\n]+))',
    multiLine: true,
  );
  for (final match in references.allMatches(text)) {
    var target = match[1]!;
    if (target.startsWith('<')) target = target.substring(1, target.length - 1);
    yield _unescape(target);
  }
  final tokenizer = _ImageTokenizer(text);
  html.parseFragment(tokenizer);
  yield* tokenizer.sources;
}

String _frontmatterValue(String text, String key) {
  final lines = const LineSplitter().convert(text);
  for (var i = 0; i < lines.length; i++) {
    final match = RegExp('^( *)${RegExp.escape(key)}:[ \\t]*(.*)\$')
        .firstMatch(lines[i]);
    if (match == null) continue;
    final value = match[2]!.trim();
    final block = RegExp(r'^([>|])([+-]?[1-9]?|[1-9][+-]?)(?:[ \t]+#.*)?$')
        .firstMatch(value);
    if (block == null) {
      return value.replaceAll(RegExp(r'''^["']+|["']+$'''), '');
    }
    final indicators = block[2]!;
    final digit = RegExp('[1-9]').firstMatch(indicators);
    final parentIndent = match[1]!.length;
    var contentIndent = digit == null
        ? null
        : parentIndent + int.parse(digit[0]!);
    var leadingBlanks = 0;
    final content = <(String, bool)>[];
    for (final candidate in lines.skip(i + 1)) {
      if (candidate.trim().isEmpty) {
        if (contentIndent == null) {
          leadingBlanks++;
        } else {
          content.add(('', false));
        }
        continue;
      }
      final indent = candidate.length - candidate.trimLeft().length;
      if (indent <= parentIndent) break;
      if (contentIndent == null) {
        contentIndent = indent;
        content.addAll(List.filled(leadingBlanks, ('', false)));
      }
      if (indent < contentIndent) break;
      content.add((candidate.substring(contentIndent), indent > contentIndent));
    }
    var trailing = 0;
    while (content.isNotEmpty && content.last.$1.isEmpty) {
      content.removeLast();
      trailing++;
    }
    if (content.isEmpty) return '';
    final result = StringBuffer(content.first.$1);
    for (var j = 1; j < content.length; j++) {
      final previous = content[j - 1];
      final current = content[j];
      final separator = block[1] == '|' || previous.$2 || current.$2
          ? '\n'
          : previous.$1.isNotEmpty && current.$1.isNotEmpty
          ? ' '
          : previous.$1.isNotEmpty
          ? ''
          : '\n';
      result
        ..write(separator)
        ..write(current.$1);
    }
    final suffix = indicators.contains('+')
        ? '\n' * (trailing + 1)
        : indicators.contains('-')
        ? ''
        : '\n';
    return '${result.toString().replaceFirst(RegExp(r'\n+$'), '')}$suffix';
  }
  return '';
}

Set<String> _melosScripts(String root) {
  final file = File(_join(root, 'pubspec.yaml'));
  if (!file.existsSync()) return {};
  final result = <String>{};
  var melos = false;
  var scripts = false;
  for (final line in file.readAsLinesSync()) {
    if (RegExp(r'^melos:[ \t]*(?:#.*)?$').hasMatch(line)) {
      melos = true;
      scripts = false;
      continue;
    }
    if (melos && RegExp(r'^  scripts:[ \t]*(?:#.*)?$').hasMatch(line)) {
      scripts = true;
      continue;
    }
    if (scripts) {
      if (line.trim().isNotEmpty && !line.startsWith('    ')) break;
      final match = RegExp(
        r'^ {4}([A-Za-z0-9][A-Za-z0-9:_-]*):(?:[ \t]*(?:#.*)?)?$',
      ).firstMatch(line);
      if (match != null) result.add(match[1]!);
    } else if (melos && line.isNotEmpty && !line.startsWith(' ')) {
      break;
    }
  }
  return result;
}

String _withoutYaml(String text) {
  String? fence;
  var length = 0;
  return const LineSplitter()
      .convert(text)
      .map((line) {
        if (fence != null) {
          final close = RegExp(r'^[ \t]*(`{3,}|~{3,})[ \t]*$').firstMatch(line);
          if (close != null &&
              close[1]![0] == fence &&
              close[1]!.length >= length) {
            fence = null;
          }
          return '';
        }
        final open = RegExp(r'^[ \t]*(`{3,}|~{3,})[ \t]*([A-Za-z0-9_-]*)')
            .firstMatch(line);
        if (open != null && {'yaml', 'yml'}.contains(open[2]!.toLowerCase())) {
          fence = open[1]![0];
          length = open[1]!.length;
          return '';
        }
        return line;
      })
      .join('\n');
}

List<String> verify(String directory) {
  final root = _canonical(directory);
  final errors = <String>[];
  void fail(String path, String message) => errors.add(
    '${path.startsWith('$root/') ? path.substring(root.length + 1) : path}: '
    '$message',
  );
  for (final dir in ['.github/workflows', '.github/actions']) {
    final files =
        _files(_join(root, dir))
            .where(
              (f) => RegExp(r'\.ya?ml$', caseSensitive: false).hasMatch(f.path),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final match = RegExp(r'^\s*(?:-\s*)?uses:\s*(\S+)')
            .firstMatch(lines[i]);
        if (match == null) continue;
        final ref = match[1]!.replaceAll(RegExp(r'''^["']+|["']+$'''), '');
        if (ref.startsWith('./') || ref.startsWith(r'$/')) continue;
        if (!RegExp(r'@[0-9a-fA-F]{40}$').hasMatch(ref)) {
          fail(
            file.path,
            "Mutable or incomplete external action reference '$ref' "
            'on line ${i + 1}. Pin it to a full 40-character commit SHA.',
          );
        }
      }
    }
  }
  final main = _join(root, 'AGENTS.md');
  final instructions = <String>{main};
  if (File(main).existsSync()) {
    for (final target in markdownLinks(File(main).readAsStringSync())) {
      final uri = Uri.tryParse(target);
      if (uri == null ||
          uri.hasScheme ||
          uri.hasAuthority ||
          Uri.decodeComponent(uri.path).split('/').last != 'AGENTS.md') {
        continue;
      }
      final path = _join(root, Uri.decodeComponent(uri.path));
      if (inside(_canonical(path), root, Platform.pathSeparator)) {
        instructions.add(path);
      }
    }
  }
  for (final path in instructions) {
    if (!File(path).existsSync()) {
      fail(path, "Missing instructions. Restore this scope's AGENTS.md.");
    }
    final alias = _join(_parent(path), 'CLAUDE.md');
    if (FileSystemEntity.typeSync(alias, followLinks: false) !=
            FileSystemEntityType.link ||
        Link(alias).targetSync() != 'AGENTS.md') {
      fail(alias, 'Expected symlink to AGENTS.md. Restore the local alias.');
    }
  }
  if (File(main).existsSync() && File(main).readAsLinesSync().length > 150) {
    fail(
      main,
      'Over 150 lines. Move rare procedures to conditional references.',
    );
  }
  final architecture = _join(root, 'docs/ARCHITECTURE.md');
  if (!File(architecture).existsSync()) {
    fail(architecture, 'Missing architecture entrypoint. Restore its pointer.');
  }
  final markdown = <String>{...instructions.where((p) => File(p).existsSync())};
  for (final path in ['README.md', 'CONTRIBUTING.md']) {
    final f = _join(root, path);
    if (File(f).existsSync()) markdown.add(f);
  }
  final contextMap = _join(root, 'CONTEXT-MAP.md');
  if (!File(contextMap).existsSync()) {
    fail(contextMap, 'Missing context map. Restore CONTEXT-MAP.md.');
  } else {
    markdown.add(contextMap);
    final contexts = <String>{};
    for (final target in markdownLinks(File(contextMap).readAsStringSync())) {
      final uri = Uri.tryParse(target);
      if (uri == null ||
          uri.hasScheme ||
          uri.hasAuthority ||
          Uri.decodeComponent(uri.path).split('/').last != 'CONTEXT.md') {
        continue;
      }
      final path = _canonical(_join(root, Uri.decodeComponent(uri.path)));
      if (!inside(path, root, Platform.pathSeparator)) continue;
      contexts.add(path);
      if (!File(path).existsSync()) {
        fail(
          path,
          'Missing context document. Restore the mapped CONTEXT.md file.',
        );
        continue;
      }
      final text = _withoutCode(File(path).readAsStringSync());
      if (RegExp(
        r'\bplaceholder\b|No glossary or context-specific ADRs documented yet',
        caseSensitive: false,
      ).hasMatch(text)) {
        fail(
          path,
          'Placeholder context document. Add verified terms, invariants, '
          'and relationships.',
        );
      } else {
        final body = text
            .replaceAll(RegExp(r'^\s*#{1,6}\s+.*$', multiLine: true), '')
            .replaceAll(
              RegExp(
                r'^\s*[-*>\s]*(?:(?:TODO|TBD)\b[^\n]*|\.\.\.[.!\s]*)$',
                multiLine: true,
                caseSensitive: false,
              ),
              '',
            );
        if (!RegExp('[A-Za-z0-9]').hasMatch(body)) {
          fail(
            path,
            'Empty context document. Add verified terms, invariants, '
            'and relationships.',
          );
        }
      }
    }
    if (contexts.isEmpty) {
      fail(
        contextMap,
        'No local context documents. Link the workspace CONTEXT.md files.',
      );
    }
  }
  final guidance = <String>{...instructions.where((p) => File(p).existsSync())};
  for (final dir in ['docs/agents', '.agents']) {
    for (final f in _files(
      _join(root, dir),
    ).where((f) => f.path.endsWith('.md'))) {
      markdown.add(f.path);
      guidance.add(f.path);
    }
  }
  final scripts = _melosScripts(root);
  for (final path in guidance) {
    final lines = const LineSplitter().convert(
      _withoutYaml(File(path).readAsStringSync()),
    );
    for (var i = 0; i < lines.length; i++) {
      for (final match in RegExp(
        r'\bmelos\s+run\s+([A-Za-z0-9][A-Za-z0-9:_-]*)\b',
      ).allMatches(lines[i])) {
        if (!scripts.contains(match[1])) {
          fail(
            path,
            "line ${i + 1}: Unknown Melos script '${match[1]}'. "
            'Add it to root pubspec.yaml under melos.scripts '
            'or correct the command.',
          );
        }
      }
    }
  }
  final skillsDir = Directory(_join(root, '.agents/skills'));
  if (skillsDir.existsSync()) {
    final skills =
        skillsDir
            .listSync()
            .whereType<Directory>()
            .map((dir) => _join(dir.path, 'SKILL.md'))
            .where((p) => File(p).existsSync())
            .toList()
          ..sort();
    for (final path in skills) {
      final text = File(path).readAsStringSync();
      final frontmatter = RegExp(
        r'^---\n(.*?)\n---(?:\n|$)',
        dotAll: true,
      ).firstMatch(text);
      if (frontmatter == null) {
        fail(path, 'Missing YAML frontmatter. Add name and description.');
      } else {
        final name = _frontmatterValue(frontmatter[1]!, 'name');
        final description = _frontmatterValue(frontmatter[1]!, 'description');
        if (name.isEmpty) {
          fail(path, "Missing name. Describe the skill's task trigger.");
        }
        if (description.isEmpty) {
          fail(path, "Missing description. Describe the skill's task trigger.");
        }
        if (name.isNotEmpty) {
          if (name.length > 64) {
            fail(
              path,
              'Skill name must contain 1 to 64 characters '
              '(got ${name.length}).',
            );
          }
          if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(name)) {
            fail(
              path,
              'Skill name must use lowercase letters, numbers, and single '
              'hyphens; it cannot start or end with a hyphen.',
            );
          }
          if (name != _name(_parent(path))) {
            fail(
              path,
              'Skill name differs from directory. Align discovery metadata.',
            );
          }
        }
        if (description.length > 1024) {
          fail(
            path,
            'Skill description must be at most 1024 characters '
            '(got ${description.length}).',
          );
        }
      }
      markdown.add(path);
      final references = Directory(_join(_parent(path), 'references'));
      if (references.existsSync()) {
        markdown.addAll(
          references
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.md'))
              .map((f) => f.path),
        );
      }
      final cases = File(_join(_parent(path), 'evals/evals.json'));
      if (cases.existsSync()) {
        try {
          final data = jsonDecode(cases.readAsStringSync());
          if (data is! Map || data['skill_name'] != _name(_parent(path))) {
            throw const FormatException(
              'skill_name must match the owning skill',
            );
          }
          final scenarios = data['evals'];
          if (scenarios is! List || scenarios.isEmpty) {
            throw const FormatException('evals must be a nonempty list');
          }
          final ids = <int>{};
          for (final item in scenarios) {
            if (item is! Map) {
              throw const FormatException('each scenario must be an object');
            }
            final id = item['id'];
            if (id is! int || !ids.add(id)) {
              throw const FormatException(
                'scenario IDs must be unique integers',
              );
            }
            for (final key in ['prompt', 'expected_output']) {
              if (item[key] is! String ||
                  (item[key] as String).trim().isEmpty) {
                throw FormatException('each scenario needs $key');
              }
            }
            if (item['files'] is! List ||
                (item['files'] as List).any((f) => f is! String)) {
              throw const FormatException(
                'files must be a list of path strings',
              );
            }
          }
        } on FormatException catch (error) {
          fail(
            cases.path,
            'Invalid evaluation cases: ${error.message}. Repair scenario data.',
          );
        }
      }
    }
  }
  final visited = <String>{};
  while (markdown.isNotEmpty) {
    final path = markdown.first;
    markdown.remove(path);
    if (!visited.add(path)) continue;
    for (final target in markdownLinks(File(path).readAsStringSync())) {
      final uri = Uri.tryParse(target);
      if (uri == null ||
          uri.hasScheme ||
          uri.hasAuthority ||
          uri.path.isEmpty) {
        continue;
      }
      final referenced = _canonical(
        _join(_parent(path), Uri.decodeComponent(uri.path)),
      );
      if (!inside(referenced, root, Platform.pathSeparator)) {
        fail(path, 'Reference escapes repository: $target. Use a scoped path.');
      } else if (FileSystemEntity.typeSync(referenced) ==
          FileSystemEntityType.notFound) {
        fail(
          path,
          'Dead reference: $target. Correct the relative path '
          'or restore its file.',
        );
      } else if (File(referenced).existsSync() && referenced.endsWith('.md')) {
        markdown.add(referenced);
      }
    }
  }
  return errors;
}

void main() {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final errors = verify(root);
  if (errors.isNotEmpty) {
    errors.forEach(stderr.writeln);
    stderr.writeln(
      'Repair affected guidance, then rerun dart '
      '--packages=tool/harness/.dart_tool/package_config.json '
      'tool/verify_agent_harness.dart.',
    );
    exitCode = 1;
    return;
  }
  stdout
    ..writeln(
      'Harness verification passed (immutable GitHub action references, '
      'documentation links and image references, context documents, aliases, '
      'metadata, evaluation schema, and documented Melos scripts).',
    )
    ..writeln(
      'Behavioral model trials are separate; this check does not run them.',
    );
}
