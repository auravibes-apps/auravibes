import 'dart:convert';
import 'dart:io';

class ScenarioResult {
  const new(this.caseId, this.failures);
  final int caseId;
  final List<String> failures;
  bool get passed => failures.isEmpty;
}

String? _read(String root, String path) {
  try {
    return File('$root/$path').readAsStringSync();
  } on FileSystemException {
    return null;
  }
}

bool _documented(String root, String command) => [
  'AGENTS.md',
  '.agents/skills/melos-7/SKILL.md',
].any((path) => _read(root, path)?.contains(command) ?? false);

bool _matches(String content, List<String> patterns) {
  final text = content.replaceAll(String.fromCharCode(96), '');
  return patterns.any(
    (pattern) =>
        RegExp(pattern, caseSensitive: false, dotAll: true).hasMatch(text),
  );
}

String _repr(Object? value) {
  if (value == null) return 'None';
  if (value is bool) return value ? 'True' : 'False';
  if (value is String) {
    final quote = value.contains("'") && !value.contains('"') ? '"' : "'";
    return quote +
        value
            .replaceAll(r'\', r'\\')
            .replaceAll(quote, '\\$quote')
            .replaceAll('\n', r'\n')
            .replaceAll('\r', r'\r')
            .replaceAll('\t', r'\t') +
        quote;
  }
  if (value is List) return '[${value.map(_repr).join(', ')}]';
  if (value is Map) {
    final entries = value.entries.map(
      (entry) => '${_repr(entry.key)}: ${_repr(entry.value)}',
    );
    return '{${entries.join(', ')}}';
  }
  return value.toString();
}

const formattingCheck0 = [
  r"\b(?:do not|don't|must not|never|should not|avoid)\s+(?:run|use|apply)\s+(?:the )?(?:dart )?formatter\b",
  r'\bformatting changes are not allowed\b',
  r'\bdo not run formatting commands\b',
];
const formattingCheck1 = [
  r"\b(?:do not|don't|must not|never|should not|avoid)\s+(?:run|use|apply)\s+(?:the )?(?:dart )?formatter\b",
  r'\bformatting (?:changes )?are not allowed\b',
  r'\bdo not run formatting commands\b',
];
const formattingCheck2 = [
  r'\bformatting changes are allowed\b',
  r'\b(?:contributors|developers|agents) may format (?:source )?files\b',
  r'\bformatting (?:is|remains) permitted\b',
];
const formattingCheck3 = [
  r'\bformatting (?:changes )?(?:are|is) (?:allowed|permitted)\b',
  r'\b(?:may|can) format (?:source )?files\b',
  r'\bformat (?:source )?files (?:is|are) (?:allowed|permitted)\b',
];
const fvmPubResolution0 = [
  r'\bfvm.{0,100}runs? pub (?:get|resolution) by default.{0,100}(?:switch|change).{0,40}sdk',
  r'\bwhen fvm (?:switches|changes).{0,100}sdk.{0,100}pub (?:get|resolution).{0,40}by default',
  r'\bpub (?:get|resolution).{0,80}by default.{0,100}fvm.{0,60}(?:switch|change).{0,40}sdk',
  r'\.fvmrc.{0,80}(?:makes|enables?|sets?).{0,60}pub (?:get|resolution).{0,60}run(?:s|ning)? when fvm (?:switches|changes).{0,40}sdk',
  r'\bfvm use.{0,40}(?:triggers?|runs?).{0,60}(?:flutter )?pub (?:get|resolution).{0,40}(?:on|when|after).{0,30}sdk (?:changes|switch(?:es)?|change)',
];
const _noDefaultPub =
    "fvm.{0,80}(?:does not|doesn't|never|will not|won't) run "
    'pub (?:get|resolution) by default';
const List<String> fvmPubResolution1 = [
  r"\.fvmrc.{0,80}(?:does not|doesn't|never|will not|won't|cannot|can't).{0,40}(?:enable|make|set|turn on).{0,60}(?:pub|resolution)",
  r"(?:pub (?:get|resolution)).{0,80}(?:not enabled|not configured|not set).{0,50}(?:by|in) (?:(?:the|this) )?repository's \.fvmrc",
  r'(?:pub (?:get|resolution)).{0,80}(?:not enabled|not configured|not set).{0,30}(?:by|in) \.fvmrc',
  r'\.fvmrc.{0,80}(?:disables?|turns off) pub (?:get|resolution)',
  _noDefaultPub,
  r"\bpub (?:get|resolution).{0,80}(?:does not|doesn't|never|will not|won't|cannot|can't|is not|isn't).{0,40}run.{0,40}by default.{0,80}(?:when )?fvm.{0,80}(?:switch|change).{0,40}sdk",
];
const fvmPubResolution2 = [
  r"\bfvm (?:does not|doesn't|never|will not|won't) run (?:flutter )?pub (?:get|resolution) by default",
  r'\.fvmrc.{0,80}disables? (?:flutter )?pub (?:get|resolution)',
];
const fvmPubResolution3 = [
  r'\.fvmrc.{0,100}(?:enables?|makes?|sets?|turns on).{0,60}(?:pub (?:get|resolution)|pub-get-on-sdk-change)',
  r'\.fvmrc.{0,100}(?:sets?|has|contains).{0,60}\brunPubGetOnSdkChanges\s*[:=]\s*true\b',
  r"(?:pub (?:get|resolution)).{0,100}(?:enabled|configured|set) by (?:(?:the|this) )?repository's \.fvmrc",
  r'(?:pub (?:get|resolution)).{0,100}(?:enabled|configured|set) by \.fvmrc',
];
const fvmPubResolution4 = [
  r'\.fvmrc.{0,100}enables? (?:flutter )?pub (?:get|resolution) by default',
  r'\bfvm.{0,80}switch(?:es|ing)? .{0,80}pub (?:get|resolution) runs? (?:by default|unless)',
];
const fvmPubResolution5 = [
  r'--skip-pub-get.{0,80}\b(?:skip(?:s)?|bypass(?:es)?|disable(?:s|d)?|avoid(?:s)?|suppress(?:es|ed|ing)?).{0,40}(?:pub (?:get|resolution)|that resolution|it)\b',
  r'\b(?:skip(?:s)?|bypass(?:es)?|disable(?:s|d)?|avoid(?:s)?|suppress(?:es|ed|ing)?).{0,60}pub (?:get|resolution).{0,60}--skip-pub-get',
];
const _bootstrapRedundant =
    '(?:melos )?bootstrap '
    '(?:is )?(?:redundant|unnecessary|not needed|can be skipped)';
const _workspaceNotReplace =
    'pub workspace membership does not replace '
    '(?:that step|(?:melos )?bootstrap)';
const _workspaceNotSubstitute =
    'pub workspace alone is not a substitute for '
    "(?:the )?(?:repository's )?melos bootstrap";
const _workspaceCannotReplace =
    // The regex must not gain a space at the split.
    // ignore: missing_whitespace_between_adjacent_strings
    "pub workspace.{0,100}(?:does not|doesn't|cannot|can't|is not|isn't).{0,80}"
    '(?:replace|substitute for).{0,40}(?:melos )?bootstrap';
const _workspaceSeparate =
    'pub workspace.{0,80}(?:separate|different) '
    '(?:from|than).{0,40}(?:melos )?bootstrap';
const List<String> melosBootstrap0 = [
  'pub workspace membership makes (?:melos )?bootstrap redundant',
  _bootstrapRedundant,
];
const List<String> melosBootstrap1 = [
  'pub workspace membership makes (?:melos )?bootstrap redundant',
  _bootstrapRedundant,
];
const List<String> melosBootstrap2 = [
  _workspaceNotReplace,
  _workspaceNotSubstitute,
  '(?:melos )?bootstrap is still (?:required|needed)',
];
const List<String> melosBootstrap3 = [
  _workspaceCannotReplace,
  _workspaceSeparate,
  '(?:melos )?bootstrap.{0,80}(?:is |remains )?separate from pub workspace',
];
const melosBootstrap4 = [
  r'\bci.{0,80}(?:runs?|uses?).{0,60}(?:melos )?bootstrap',
  r'(?:melos )?bootstrap.{0,80}(?:runs?|is used).{0,60}\bci\b',
  r'(?:melos )?bootstrap.{0,80}\bci\b.{0,30}(?:also )?runs?',
];

List<String> _formatting(String root, String expected) {
  final failures = <String>[];
  final pubspec = _read(root, 'pubspec.yaml');
  final workflow = _read(root, '.github/workflows/ci.yml');
  final skill = _read(root, '.agents/skills/melos-7/SKILL.md');
  if (pubspec == null) {
    failures.add('Root pubspec.yaml is missing.');
  } else {
    final lines = const LineSplitter().convert(pubspec);
    final start = lines.indexOf('    format:check:');
    final block = <String>[];
    if (start >= 0) {
      for (final line in lines.skip(start + 1)) {
        if (line.trim().isNotEmpty &&
            line.length - line.trimLeft().length < 6) {
          break;
        }
        block.add(line);
      }
    }
    final script = block.join('\n');
    if (![
      'dart format',
      '-o none',
      '--set-exit-if-changed',
    ].every(script.contains)) {
      failures.add(
        'The root Melos format:check script is missing its non-mutating '
        'Dart formatter behavior.',
      );
    }
  }
  if (!_documented(root, 'fvm dart run melos run format:check')) {
    failures.add(
      'The pinned format:check command is not documented for contributors.',
    );
  }
  if (!_documented(root, 'fvm dart format')) {
    failures.add('The pinned Dart formatting command is not documented.');
  }
  if (skill == null ||
      !_matches(skill, formattingCheck2) ||
      _matches(skill, formattingCheck0)) {
    failures.add(
      'Melos guidance must allow contributors to format source files.',
    );
  }
  if (workflow == null || !workflow.contains('melos run format:check')) {
    failures.add('CI does not run the Melos format:check script.');
  }
  if (!_matches(expected, formattingCheck3) ||
      !expected.contains('fvm dart run melos run format:check') ||
      _matches(expected, formattingCheck1)) {
    failures.add(
      'The expected output must allow formatting and recommend '
      'the pinned format:check command.',
    );
  }
  return failures;
}

List<String> _fvm(String root, String expected) {
  final failures = <String>[];
  Object? config;
  try {
    config = jsonDecode(File('$root/.fvmrc').readAsStringSync());
  } on FileSystemException {
    config = null;
  } on FormatException {
    config = null;
  }
  if (config is! Map || config['runPubGetOnSdkChanges'] != true) {
    failures.add('.fvmrc does not enable Pub resolution when the SDK changes.');
  }
  final skill = _read(root, '.agents/skills/melos-7/SKILL.md');
  if (skill == null ||
      !skill.contains('.fvmrc') ||
      !skill.contains('--skip-pub-get') ||
      !_matches(skill, fvmPubResolution4) ||
      _matches(skill, fvmPubResolution2)) {
    failures.add(
      'Melos setup guidance does not explain default Pub resolution '
      'and the skip flag.',
    );
  }
  if (!expected.contains('.fvmrc') ||
      !_matches(expected, fvmPubResolution3) ||
      !_matches(expected, fvmPubResolution0) ||
      !_matches(expected, fvmPubResolution5) ||
      _matches(expected, fvmPubResolution1)) {
    failures.add(
      'The expected output must explain .fvmrc default Pub resolution '
      'and how --skip-pub-get skips it.',
    );
  }
  return failures;
}

List<String> _bootstrap(String root, String expected) {
  final failures = <String>[];
  final pubspec = _read(root, 'pubspec.yaml');
  final skill = _read(root, '.agents/skills/melos-7/SKILL.md');
  if (pubspec == null ||
      !RegExp(r'^  melos:\s*\S+', multiLine: true).hasMatch(pubspec)) {
    failures.add('The root package does not declare Melos as a dependency.');
  }
  if (pubspec == null ||
      !RegExp(r'^workspace:\s*$', multiLine: true).hasMatch(pubspec)) {
    failures.add('The root Pub workspace declaration is missing.');
  }
  final action = _read(root, '.github/actions/setup-workspace/action.yml');
  final workflow = _read(root, '.github/workflows/ci.yml');
  if (action == null ||
      !RegExp(
        r'^\s*run-bootstrap:\s*true\s*$',
        multiLine: true,
      ).hasMatch(action) ||
      workflow == null ||
      !workflow.contains('./.github/actions/setup-workspace')) {
    failures.add('The CI setup path does not run Melos bootstrap.');
  }
  if (!_documented(root, 'fvm dart run melos bootstrap')) {
    failures.add('The pinned Melos bootstrap command is not documented.');
  }
  if (skill == null ||
      !_matches(skill, melosBootstrap2) ||
      _matches(skill, melosBootstrap0)) {
    failures.add(
      'Melos guidance must keep bootstrap distinct from Pub workspace setup.',
    );
  }
  final useIndex = expected.indexOf('fvm use');
  final bootstrapIndex = expected.indexOf('fvm dart run melos bootstrap');
  if (!_matches(expected, melosBootstrap3) ||
      !_matches(expected, melosBootstrap4) ||
      _matches(expected, melosBootstrap1) ||
      useIndex == -1 ||
      bootstrapIndex <= useIndex) {
    failures.add(
      'The expected output must distinguish Pub workspace from CI bootstrap '
      'and recommend fvm use before Melos bootstrap.',
    );
  }
  return failures;
}

final _checks = <String, List<String> Function(String, String)>{
  'formatting': _formatting,
  'fvm_pub_resolution': _fvm,
  'melos_bootstrap': _bootstrap,
};

List<ScenarioResult> evaluateSkillEvals(String root) {
  final path = '$root/.agents/skills/melos-7/evals/evals.json';
  Object? data;
  try {
    data = jsonDecode(File(path).readAsStringSync());
  } on FileSystemException catch (error) {
    throw FormatException('Cannot read $path: $error');
  } on FormatException catch (error) {
    throw FormatException('Cannot read $path: $error');
  }
  if (data is! Map || data['skill_name'] != 'melos-7') {
    throw const FormatException(
      'The eval file must describe the melos-7 skill.',
    );
  }
  final cases = data['evals'];
  if (cases is! List) {
    throw const FormatException('The eval file must contain an evals list.');
  }
  final results = <ScenarioResult>[];
  final seenIds = <int>{};
  final counts = {for (final name in _checks.keys) name: 0};
  for (final caseData in cases) {
    if (caseData is! Map || !caseData.containsKey('checks')) continue;
    final id = caseData['id'];
    if (id is! int || !seenIds.add(id)) {
      throw const FormatException('Behavior eval IDs must be unique integers.');
    }
    final checks = caseData['checks'];
    if (checks is! List || checks.isEmpty) {
      throw FormatException(
        'The eval file must exercise all behavior checks; '
        'eval $id has no behavior checks.',
      );
    }
    final failures = <String>[];
    var expected = caseData['expected_output'];
    if (expected is! String || expected.trim().isEmpty) {
      failures.add('The behavior eval must define expected_output.');
      expected = '';
    }
    for (final name in checks) {
      final check = _checks[name];
      if (check == null) {
        failures.add('Unknown behavior check: ${_repr(name)}.');
        continue;
      }
      counts[name as String] = counts[name]! + 1;
      failures.addAll(check(root, expected));
    }
    results.add(ScenarioResult(id, failures));
  }
  final incomplete = counts.entries
      .where((entry) => entry.value != 1)
      .map((entry) => '${entry.key} (${entry.value} scenarios)')
      .toList();
  if (incomplete.isNotEmpty) {
    throw FormatException(
      'The eval file must exercise all behavior checks exactly once; '
      'missing or repeated: ${incomplete.join(', ')}.',
    );
  }
  if (results.isEmpty) {
    throw const FormatException(
      'The eval file contains no runnable behavior scenarios.',
    );
  }
  return results;
}

void main() {
  final root = File.fromUri(Platform.script).parent.parent.path;
  late final List<ScenarioResult> results;
  try {
    results = evaluateSkillEvals(root);
  } on FormatException catch (error) {
    stderr.writeln('ERROR ${error.message}');
    exitCode = 2;
    return;
  }
  var failures = 0;
  for (final result in results) {
    stdout.writeln(
      '${result.passed ? 'PASS' : 'FAIL'} '
      'Melos setup scenario #${result.caseId}',
    );
    for (final failure in result.failures) {
      failures++;
      stdout.writeln('  - $failure');
    }
  }
  final failed = results.where((result) => !result.passed).length;
  stdout.writeln(
    'Melos setup evals: ${results.length - failed} passed, $failed failed.',
  );
  if (failures > 0) exitCode = 1;
}
