import 'dart:convert';
import 'dart:io';

String htmlEscape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#x27;');

String text(Object? value) => htmlEscape('$value'.replaceAll('\n', ' '))
    .replaceAllMapped(
      RegExp(r'[`\[\]*_!|#~\\]'),
      (match) => '&#${match[0]!.codeUnitAt(0)};',
    );

String pathList(List<dynamic> paths) {
  final shown = paths.take(40);
  final lines = [
    '<ul>',
    ...shown.map((path) => '<li><code>${text(path)}</code></li>'),
    '</ul>',
  ];
  if (paths.length > 40) {
    lines.add('${paths.length - 40} more paths. See full artifact below.');
  }
  return lines.join('\n');
}

String artifactLink(String url, String label) => url.isEmpty
    ? '$label: artifact URL unavailable.'
    : '<a href="${htmlEscape(url)}">$label</a>';

dynamic requiredValue(Map<String, dynamic> map, String key) {
  if (!map.containsKey(key)) {
    throw FormatException('Missing required field: $key');
  }
  return map[key];
}

String? timingLookupSummary(String log) {
  const prefix = 'Lookup metrics:';
  final lines = const LineSplitter()
      .convert(log)
      .where((line) => line.startsWith(prefix));
  if (lines.isEmpty) return null;
  final values = <String, int>{};
  for (final part
      in lines.first.substring(prefix.length).trim().split(RegExp(r'\s+'))) {
    final index = part.indexOf('=');
    if (index < 0) continue;
    final value = int.tryParse(part.substring(index + 1));
    if (value == null) return null;
    values[part.substring(0, index)] = value;
  }
  const required = [
    'duration_ms',
    'main_runs_examined',
    'artifact_list_requests',
    'artifact_download_requests',
  ];
  if (!required.every(values.containsKey)) return null;
  final lists = values['artifact_list_requests']!;
  final downloads = values['artifact_download_requests']!;
  return 'Historical timing lookup: '
      '${(values['duration_ms']! / 1000).toStringAsFixed(1)} s; '
      '${values['main_runs_examined']} main runs examined; '
      '${lists + downloads} artifact requests '
      '($lists ${lists == 1 ? 'listing request' : 'listing requests'}, '
      '$downloads ${downloads == 1 ? 'download' : 'downloads'}).';
}

String planSummary(
  Map<String, dynamic> manifest,
  Map<String, dynamic> matrix,
  String timingSource,
  String artifactUrl, [
  String timingLookup = '',
]) {
  final mode = requiredValue(manifest, 'mode');
  final reason = manifest['reason'] ?? '';
  final lines = [
    '## Test plan',
    'Mode: ${text(mode)}',
    'Reason: ${text(reason)}',
    'Timing source: ${text(timingSource)}',
  ];
  final timing = timingLookupSummary(timingLookup);
  if (timing != null) lines.add(timing);
  if (mode == 'full') {
    final intent = reason == 'non-PR run'
        ? 'Intentional full run'
        : 'Selector fallback';
    lines.add('$intent. The full applicable test suite will run.');
  } else if (mode == 'none') {
    lines.add('No tests were scheduled.');
  } else {
    for (final entry
        in (manifest['packages'] as Map<String, dynamic>? ?? {}).entries) {
      lines.addAll([
        '### Package: <code>${text(entry.key)}</code>',
        pathList(entry.value as List<dynamic>),
      ]);
    }
  }
  for (final row in matrix['include'] as List<dynamic>) {
    final fields = row as Map<String, dynamic>;
    for (final key in ['package', 'shardMode', 'shardIndex', 'totalShards']) {
      requiredValue(fields, key);
    }
    lines.add(
      '- Package: <code>${text(row['package'])}</code>. Shard mode: ${text(row['shardMode'])}. Shard: ${text(row['shardIndex'])}/${text(row['totalShards'])}.',
    );
  }
  lines.addAll(['', artifactLink(artifactUrl, 'Full test-plan artifact')]);
  return '${lines.join('\n')}\n';
}

String shellQuote(String value) {
  if (value.isEmpty) return "''";
  if (!RegExp('[^a-zA-Z0-9_@%+=:,./-]').hasMatch(value)) return value;
  return "'${value.replaceAll("'", "'\"'\"'")}'";
}

String replayCommand(Map<String, dynamic> command) {
  final arguments = (command['arguments'] as List<dynamic>)
      .cast<String>()
      .where((arg) => !arg.startsWith('--file-reporter='));
  final args = [
    command['tool'] as String,
    ...arguments,
  ].map(shellQuote).join(' ');
  return '(cd ${shellQuote(command['package'] as String)} && fvm $args)';
}

String shardSummary(
  Map<String, dynamic> manifest,
  Map<String, dynamic> row,
  String timingSource,
  List<Map<String, dynamic>> commands,
  bool failed,
  String artifactUrl,
) {
  requiredValue(manifest, 'mode');
  for (final key in ['package', 'shardMode', 'shardIndex', 'totalShards']) {
    requiredValue(row, key);
  }
  final shardLine =
      'Shard mode: ${text(row['shardMode'])}. '
      'Shard: ${text(row['shardIndex'])}/${text(row['totalShards'])}.';
  final lines = [
    '## Test shard',
    'Mode: ${text(manifest['mode'])}',
    'Reason: ${text(manifest['reason'] ?? '')}',
    'Timing source: ${text(timingSource)}',
    'Package: <code>${text(row['package'])}</code>',
    shardLine,
  ];
  final paths = row['shardMode'] == 'timed'
      ? row['paths'] ?? <Object?>[]
      : (manifest['packages'] as Map<String, dynamic>? ?? {})[row['package']] ??
            <Object?>[];
  if (manifest['mode'] == 'full' && row['shardMode'] != 'timed') {
    lines.add('The full applicable package test suite uses native sharding.');
  } else {
    lines.addAll([
      if (row['shardMode'] == 'timed')
        'Timed shard paths:'
      else
        'Selected paths (native sharding divides this selection):',
      pathList(paths as List<dynamic>),
    ]);
  }
  if (failed) {
    lines.addAll([
      '### Failed shard replay',
      'Run from repository root. Package directory appears in each command.',
      'Runner-only file reporter output is omitted.',
    ]);
    for (final command in commands) {
      final replay = replayCommand(command);
      final characters = replay.runes.toList();
      lines.add(
        '<pre>${htmlEscape(String.fromCharCodes(characters.take(12000)))}</pre>',
      );
      if (characters.length > 12000) {
        lines.add(
          'Command truncated. Copy full command from shard report artifact.',
        );
      }
    }
  }
  lines.addAll(['', artifactLink(artifactUrl, 'Full shard report artifact')]);
  return '${lines.join('\n')}\n';
}

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> readCommands(String directory) {
  final dir = Directory(directory);
  if (!dir.existsSync()) return [];
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where(
            (file) =>
                RegExp(r'^command-.*\.json$')
                    .hasMatch(file.uri.pathSegments.last),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return files.map((file) => readJson(file.path)).toList();
}

void main(List<String> args) {
  if (args.isEmpty ||
      !['plan', 'shard', 'replay'].contains(args.first) ||
      args.length.isEven) {
    stderr.writeln(
      'Usage: ci_summary.dart <plan|shard|replay> '
      '[--plan-dir DIR] [--report-dir DIR]',
    );
    exitCode = 2;
    return;
  }
  final options = <String, String>{};
  for (var i = 1; i < args.length; i += 2) {
    if (!['--plan-dir', '--report-dir'].contains(args[i])) {
      throw ArgumentError('Unknown option: ${args[i]}');
    }
    options[args[i]] = args[i + 1];
  }
  final kind = args.first;
  if (kind == 'replay') {
    final reportDir = options['--report-dir']!;
    File('$reportDir/local-replay.txt').writeAsStringSync(
      '${readCommands(reportDir).map(replayCommand).join('\n')}\n',
    );
    return;
  }
  final planDir = options['--plan-dir']!;
  final manifest = readJson('$planDir/changed-tests.json');
  final timingSource = File('$planDir/timing-source.txt')
      .readAsStringSync()
      .trim();
  final env = Platform.environment;
  final String summary;
  if (kind == 'plan') {
    summary = planSummary(
      manifest,
      readJson('$planDir/matrix.json'),
      timingSource,
      env['ARTIFACT_URL'] ?? '',
      File('$planDir/timing-lookup.txt').readAsStringSync(),
    );
  } else {
    final shard = shardSummary(
      manifest,
      jsonDecode(env['MATRIX_ROW']!) as Map<String, dynamic>,
      timingSource,
      readCommands(options['--report-dir']!),
      env['TEST_OUTCOME'] == 'failure',
      env['ARTIFACT_URL'] ?? '',
    );
    final artifact = artifactLink(
      env['PLAN_ARTIFACT_URL'] ?? '',
      'Full test-plan artifact',
    );
    summary = '$shard$artifact\n';
  }
  File(env['GITHUB_STEP_SUMMARY']!)
      .writeAsStringSync(summary, mode: FileMode.append);
}
