import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

const setup =
    r'flutter_pin=$(dart --packages=tool/standalone_package_config.json '
    r'tool/flutter_pin.dart) && fvm use "$flutter_pin" --skip-pub-get';
const bootstrap = 'fvm dart run melos bootstrap';

ProcessResult run(List<String> command, String cwd, {bool check = true}) {
  final result = Process.runSync(
    command.first,
    command.skip(1).toList(),
    workingDirectory: cwd,
  );
  if (check && result.exitCode != 0) {
    final detail = '${result.stderr}'.trim();
    throw StateError(
      detail.isEmpty ? 'command failed: ${command.first}' : detail,
    );
  }
  return result;
}

String resolved(String path) {
  var normalized = Directory(path).absolute.uri.normalizePath().toFilePath();
  if (normalized.length > 1 &&
      !RegExp(r'^[A-Za-z]:[\\/]$').hasMatch(normalized)) {
    normalized = normalized.replaceFirst(RegExp(r'[\\/]$'), '');
  }
  try {
    return File(normalized).resolveSymbolicLinksSync();
  } on FileSystemException {
    final parent = Directory(normalized).parent.path;
    if (parent == normalized) return normalized;
    final suffix = normalized
        .substring(parent.length)
        .replaceFirst(RegExp(r'^[\\/]+'), '');
    final base = resolved(parent);
    return base.endsWith(Platform.pathSeparator)
        ? '$base$suffix'
        : '$base${Platform.pathSeparator}$suffix';
  }
}

List<Map<String, dynamic>> parseWorktrees(String output) {
  final result = <Map<String, dynamic>>[];
  var current = <String, dynamic>{};
  for (final line in [...const LineSplitter().convert(output), '']) {
    if (line.isEmpty) {
      if (current.isNotEmpty) result.add(current);
      current = <String, dynamic>{};
    } else if (line.startsWith('worktree ')) {
      current['path'] = line.substring(9);
    } else if (line.startsWith('branch refs/heads/')) {
      current['branch'] = line.substring(18);
    } else if (line == 'detached') {
      current['branch'] = '(detached)';
    } else if (line.startsWith('locked') || line.startsWith('prunable')) {
      final key = line.startsWith('locked') ? 'locked' : 'prunable';
      final detail = line.substring(key.length).trim();
      current[key] = detail.isEmpty ? true : detail;
    }
  }
  return result;
}

bool mentionsIssue(dynamic value, int issue) =>
    value is String &&
    RegExp(
      '(^|[^A-Za-z0-9])(?:issue[-_/]?)?$issue(?![A-Za-z0-9])',
      caseSensitive: false,
    ).hasMatch(value);

dynamic readJson(String path) => jsonDecode(File(path).readAsStringSync());
String? pin(String root) {
  try {
    final config = readJson('$root/.fvmrc');
    final value = config is Map ? config['flutter'] : null;
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  } on Object catch (_) {
    return null;
  }
}

(bool, String) packageCheck(String root) {
  final path = '$root/.dart_tool/package_config.json';
  try {
    final config = readJson(path);
    if (config is! Map || config['packages'] is! List) {
      return (false, 'invalid workspace package list');
    }
    final packages = (config['packages'] as List)
        .whereType<Map<dynamic, dynamic>>()
        .where((p) => p['name'] == 'auravibes_app');
    if (packages.isEmpty) {
      return (false, 'does not contain workspace package auravibes_app');
    }
    final rootUri = packages.first['rootUri'];
    if (rootUri is! String) {
      return (false, 'workspace package is missing rootUri');
    }
    final uri = Uri.parse(rootUri);
    if (uri.hasScheme &&
        (uri.scheme != 'file' ||
            (uri.host.isNotEmpty && uri.host != 'localhost'))) {
      return (false, 'unsupported workspace URI scheme: ${uri.scheme}');
    }
    final packageRoot = uri.hasScheme
        ? uri.replace(host: '').toFilePath()
        : Directory('$root/.dart_tool').absolute.uri
              .resolveUri(uri)
              .toFilePath();
    if (resolved(packageRoot) != resolved('$root/apps/auravibes_app')) {
      return (false, 'workspace package resolves outside this worktree');
    }
    return (true, 'resolved to current worktree');
  } on Object catch (error) {
    return (false, 'unreadable or invalid: $error');
  }
}

List<Map<String, dynamic>> readiness(String root) {
  final link = '$root/.fvm/flutter_sdk';
  final version = pin(root);
  final sdkOk =
      version != null &&
      FileSystemEntity.typeSync(link, followLinks: false) ==
          FileSystemEntityType.link &&
      Directory(link).existsSync() &&
      resolved(link).split(Platform.pathSeparator).last == version;
  final (packageOk, detail) = packageCheck(root);
  return [
    {
      'name': 'pinned Flutter SDK',
      'ok': sdkOk,
      'path': link,
      'detail': sdkOk ? null : 'link does not match .fvmrc',
    },
    {
      'name': 'resolved Pub workspace config',
      'ok': packageOk,
      'path': '$root/.dart_tool/package_config.json',
      'detail': detail,
    },
    {
      'name': 'app DevTools configuration',
      'ok': File('$root/apps/auravibes_app/devtools_options.yaml').existsSync(),
      'path': '$root/apps/auravibes_app/devtools_options.yaml',
    },
  ];
}

List<Map<String, dynamic>> worktreeStatus(String root) {
  final result = <Map<String, dynamic>>[];
  for (final item in parseWorktrees(
    '${run(['git', 'worktree', 'list', '--porcelain'], root).stdout}',
  )) {
    final path = item['path'] as String;
    final record = <String, dynamic>{
      'path': path,
      'branch': item['branch'] ?? '(unknown)',
      'locked': item['locked'] ?? false,
    };
    if (item.containsKey('prunable') || !Directory(path).existsSync()) {
      record.addAll({
        'state': item.containsKey('prunable') ? 'prunable' : 'missing',
        'changed_files': 0,
        'ready': false,
        'blocked': ['worktree is missing'],
      });
    } else {
      try {
        final result = run([
          'git',
          'status',
          '--porcelain',
          '--untracked-files=normal',
        ], path);
        final output = '${result.stdout}';
        final count = const LineSplitter().convert(output).length;
        record.addAll({
          'state': count == 0 ? 'clean' : 'dirty',
          'changed_files': count,
        });
      } on Object catch (error) {
        record.addAll({
          'state': 'error',
          'error': '$error',
          'changed_files': 0,
        });
      }
      final blocked = readiness(path)
          .where((c) => c['ok'] != true)
          .map((c) => c['name'] as String)
          .toList();
      if (record['state'] == 'error') {
        blocked.insert(0, 'git status unavailable');
      }
      record.addAll({'blocked': blocked, 'ready': blocked.isEmpty});
    }
    result.add(record);
  }
  return result;
}

Map<String, dynamic> githubTarget(String root, int issue) {
  const fields = 'number,title,state,url,labels';
  final first = run(
    ['gh', 'issue', 'view', '$issue', '--json', fields],
    root,
    check: false,
  );
  if (first.exitCode == 0) {
    return {
      'kind': 'issue',
      ...jsonDecode('${first.stdout}') as Map<String, dynamic>,
    };
  }
  final second = run(
    ['gh', 'pr', 'view', '$issue', '--json', '$fields,headRefName'],
    root,
    check: false,
  );
  if (second.exitCode == 0) {
    return {
      'kind': 'pull request',
      ...jsonDecode('${second.stdout}') as Map<String, dynamic>,
    };
  }
  throw StateError(
    [
      first.stderr,
      second.stderr,
    ].map((s) => '$s'.trim()).where((s) => s.isNotEmpty).join('; '),
  );
}

Map<String, dynamic> issueConflicts(
  String root,
  int issue,
  Map<String, dynamic> target,
) {
  final refs = run([
    'git',
    'for-each-ref',
    '--format=%(refname:short)',
    'refs/heads',
  ], root);
  final branches = const LineSplitter().convert('${refs.stdout}');
  final current = '${run(['git', 'branch', '--show-current'], root).stdout}'
      .trim();
  final worktrees = parseWorktrees(
    '${run(['git', 'worktree', 'list', '--porcelain'], root).stdout}',
  );
  // ponytail: scans 1,000 open PRs; larger repos need paginated issue search.
  final prResult = run([
    'gh',
    'pr',
    'list',
    '--state',
    'open',
    '--limit',
    '1000',
    '--json',
    'number,title,body,headRefName,url',
  ], root);
  final prs = jsonDecode('${prResult.stdout}') as List;
  return {
    'branches': branches
        .where((b) => b != current && mentionsIssue(b, issue))
        .toList(),
    'worktrees': worktrees
        .where(
          (w) =>
              resolved(w['path'] as String) != root &&
              mentionsIssue(w['branch'], issue),
        )
        .toList(),
    'pull_requests': prs
        .whereType<Map<dynamic, dynamic>>()
        .where(
          (p) =>
              p['number'] != target['number'] &&
              [
                'title',
                'body',
                'headRefName',
              ].any((f) => mentionsIssue(p[f], issue)),
        )
        .toList(),
  };
}

Map<String, String> check(
  String name,
  String status,
  String expected,
  String observed,
  String next,
) => {
  'name': name,
  'status': status,
  'expected': expected,
  'observed': observed,
  'next_step': next,
};

bool? canAccess(String path, int mode) {
  try {
    final libc = Platform.isWindows
        ? DynamicLibrary.open('msvcrt.dll')
        : DynamicLibrary.process();
    final malloc = libc
        .lookupFunction<
          Pointer<Uint8> Function(IntPtr),
          Pointer<Uint8> Function(int)
        >('malloc');
    final free = libc
        .lookupFunction<
          Void Function(Pointer<Uint8>),
          void Function(Pointer<Uint8>)
        >('free');
    if (Platform.isWindows) {
      final access = libc
          .lookupFunction<
            Int32 Function(Pointer<Uint16>, Int32),
            int Function(Pointer<Uint16>, int)
          >('_waccess');
      final units = path.codeUnits;
      final pointer = malloc((units.length + 1) * 2);
      if (pointer == nullptr) return null;
      try {
        pointer.cast<Uint16>().asTypedList(units.length + 1).setAll(0, [
          ...units,
          0,
        ]);
        return access(pointer.cast<Uint16>(), mode) == 0;
      } finally {
        free(pointer);
      }
    }
    final access = libc
        .lookupFunction<
          Int32 Function(Pointer<Uint8>, Int32),
          int Function(Pointer<Uint8>, int)
        >('access');
    final bytes = utf8.encode(path);
    final pointer = malloc(bytes.length + 1);
    if (pointer == nullptr) return null;
    try {
      pointer.asTypedList(bytes.length + 1).setAll(0, [...bytes, 0]);
      return access(pointer, mode) == 0;
    } finally {
      free(pointer);
    }
  } on Object catch (_) {
    return null;
  }
}

bool? writable(String path) => canAccess(path, 2);

String shellQuote(String value) =>
    RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$').hasMatch(value)
    ? value
    : "'${value.replaceAll("'", "'\"'\"'")}'";

List<Map<String, String>> doctor(
  String root, {
  String? pubCache,
  bool? Function(String)? canWrite,
}) {
  final checks = <Map<String, String>>[];
  final names = Platform.isWindows
      ? ['fvm.exe', 'fvm.bat', 'fvm.cmd', 'fvm.com']
      : ['fvm'];
  final fvm = (Platform.environment['PATH'] ?? '')
      .split(Platform.isWindows ? ';' : ':')
      .expand((p) => names.map((name) => '$p${Platform.pathSeparator}$name'))
      .where(
        (p) =>
            File(p).existsSync() &&
            (Platform.isWindows || canAccess(p, 1) == true),
      )
      .firstOrNull;
  checks.add(
    check(
      'FVM CLI',
      fvm == null ? 'mismatch' : 'pass',
      'fvm available in PATH',
      fvm == null ? 'not found in PATH' : 'found at $fvm',
      fvm == null ? 'dart pub global activate fvm' : 'No action required.',
    ),
  );
  final version = pin(root);
  final link = '$root/.fvm/flutter_sdk';
  final repair = version == null
      ? 'git diff -- .fvmrc'
      : fvm == null
      ? 'dart pub global activate fvm'
      : setup;
  var sdkStatus = 'mismatch';
  var observed = '';
  var sdkNext = repair;
  if (version == null) {
    sdkStatus = 'unknown';
    try {
      final config = readJson('$root/.fvmrc');
      final value = config is Map ? config['flutter'] : null;
      observed = value is String && value.trim().isEmpty
          ? '.fvmrc has an empty flutter version'
          : '.fvmrc is missing a valid flutter version';
    } on Object catch (error) {
      observed = 'could not read .fvmrc: $error';
    }
  } else if (FileSystemEntity.typeSync(link, followLinks: false) !=
      FileSystemEntityType.link) {
    observed = FileSystemEntity.typeSync(link) == FileSystemEntityType.notFound
        ? 'missing .fvm/flutter_sdk link'
        : 'not an FVM symlink';
  } else if (FileSystemEntity.typeSync(link) == FileSystemEntityType.notFound) {
    observed = 'dangling .fvm/flutter_sdk link';
  } else if (!Directory(link).existsSync()) {
    observed = 'SDK link target is not a directory: ${resolved(link)}';
  } else {
    final sdk = resolved(link);
    if (sdk.split(Platform.pathSeparator).last != version) {
      observed =
          'SDK link resolves to directory '
          '${sdk.split(Platform.pathSeparator).last}: $sdk';
    } else {
      final metadata = '$sdk/bin/cache/flutter.version.json';
      try {
        final data = readJson(metadata);
        final actual = data is Map ? data['frameworkVersion'] : null;
        if (actual is! String || actual.isEmpty) {
          sdkStatus = 'unknown';
          observed =
              'SDK link target is named $version; '
              'frameworkVersion unavailable in $metadata';
          sdkNext = 'cat ${shellQuote(metadata)}';
        } else if (actual != version) {
          observed = 'flutter.version.json reports Flutter $actual';
        } else {
          sdkStatus = 'pass';
          observed = 'Flutter $actual at $sdk';
          sdkNext = 'No action required.';
        }
      } on Object catch (error) {
        sdkStatus = 'unknown';
        observed =
            'SDK link target is named $version; '
            'version metadata unavailable or unreadable at $metadata: $error';
        sdkNext = 'cat ${shellQuote(metadata)}';
      }
    }
  }
  checks.add(
    check(
      'pinned Flutter SDK',
      sdkStatus,
      version == null ? 'Flutter version from .fvmrc' : 'Flutter $version',
      observed,
      sdkNext,
    ),
  );
  const melosExpected =
      'melos.sdkPath=.fvm/flutter_sdk and melos.command.bootstrap configured';
  var melosReady = false;
  try {
    final lines = File('$root/pubspec.yaml').readAsLinesSync();
    final start = lines.indexOf('melos:');
    String? sdkPath;
    var inCommand = false;
    var foundBootstrap = false;
    if (start >= 0) {
      for (final line in lines.skip(start + 1)) {
        final stripped = line.trim();
        if (stripped.isEmpty || stripped.startsWith('#')) continue;
        final indent = line.length - line.trimLeft().length;
        if (indent == 0) break;
        if (indent == 2 && stripped.startsWith('sdkPath:')) {
          sdkPath = stripped
              .substring(8)
              .split('#')
              .first
              .trim()
              .replaceAll(RegExp(r'''^["']|["']$'''), '');
        }
        if (indent == 2) inCommand = stripped == 'command:';
        if (inCommand && indent == 4 && stripped.startsWith('bootstrap:')) {
          foundBootstrap = true;
        }
      }
    }
    melosReady = sdkPath == '.fvm/flutter_sdk' && foundBootstrap;
    final sdkDescription = sdkPath == null
        ? 'melos.sdkPath missing'
        : 'melos.sdkPath=$sdkPath';
    final bootstrapDescription = foundBootstrap ? 'configured' : 'missing';
    checks.add(
      check(
        'Melos bootstrap configuration',
        melosReady ? 'pass' : 'mismatch',
        melosExpected,
        '$sdkDescription; melos.command.bootstrap $bootstrapDescription',
        melosReady ? 'No action required.' : 'git diff -- pubspec.yaml',
      ),
    );
  } on Object catch (error) {
    checks.add(
      check(
        'Melos bootstrap configuration',
        'unknown',
        melosExpected,
        'could not read pubspec.yaml: $error',
        'git diff -- pubspec.yaml',
      ),
    );
  }
  final steps = <String>[];
  if (!melosReady) {
    steps.add('git diff -- pubspec.yaml');
  } else if (version == null) {
    steps.add('git diff -- .fvmrc');
  } else {
    if (fvm == null) steps.add('dart pub global activate fvm');
    if (sdkStatus != 'pass') steps.add(setup);
    steps.add(bootstrap);
  }
  final next = steps.length == 1
      ? steps.single
      : [for (var i = 0; i < steps.length; i++) '${i + 1}. ${steps[i]}']
            .join('\n');
  final configPath = '$root/.dart_tool/package_config.json';
  final expectedRoot = resolved('$root/apps/auravibes_app');
  var packageStatus = 'mismatch';
  var packageObserved = '';
  var packageNext = next;
  try {
    final config = readJson(configPath);
    final packages = config is Map ? config['packages'] : null;
    if (packages is! List) {
      packageObserved = 'invalid package configuration package list';
    } else {
      final entries = packages.whereType<Map<dynamic, dynamic>>().where(
        (p) => p['name'] == 'auravibes_app',
      );
      final rootUri = entries.isEmpty ? null : entries.first['rootUri'];
      if (entries.isEmpty) {
        packageObserved = 'missing auravibes_app package entry';
      } else if (rootUri is! String) {
        packageObserved = 'auravibes_app entry has no rootUri';
      } else {
        final uri = Uri.parse(rootUri);
        if (uri.hasScheme &&
            (uri.scheme != 'file' ||
                (uri.host.isNotEmpty && uri.host != 'localhost'))) {
          packageStatus = 'unknown';
          packageObserved = 'unsupported workspace URI scheme: ${uri.scheme}';
          packageNext = 'cat ${shellQuote(configPath)}';
        } else {
          final path = uri.hasScheme
              ? uri.replace(host: '').toFilePath()
              : Directory('$root/.dart_tool').absolute.uri
                    .resolveUri(uri)
                    .toFilePath();
          final observedRoot = resolved(path);
          if (observedRoot != expectedRoot) {
            final scope =
                observedRoot.startsWith('$root${Platform.pathSeparator}')
                ? 'not the expected app package directory'
                : 'outside this worktree';
            packageObserved =
                'auravibes_app rootUri resolves to $observedRoot ($scope)';
          } else if (!Directory(observedRoot).existsSync()) {
            packageObserved =
                'auravibes_app package directory is missing at $observedRoot';
          } else {
            packageStatus = 'pass';
            packageObserved =
                'auravibes_app resolves to $observedRoot in this worktree';
            packageNext = 'No action required.';
          }
        }
      }
    }
  } on FileSystemException catch (error) {
    if (!File(configPath).existsSync()) {
      packageObserved =
          'missing package configuration; bootstrap history unknown';
    } else {
      packageStatus = 'unknown';
      packageObserved = 'could not read package configuration: $error';
      packageNext = 'cat ${shellQuote(configPath)}';
    }
  } on FormatException catch (error) {
    packageObserved = 'invalid package configuration JSON: $error';
  }
  checks.add(
    check(
      'resolved Pub workspace config',
      packageStatus,
      'auravibes_app resolves to $expectedRoot',
      packageObserved,
      packageNext,
    ),
  );
  final home =
      Platform.environment['HOME'] ??
      Platform.environment['USERPROFILE'] ??
      root;
  var cache =
      pubCache ?? Platform.environment['PUB_CACHE'] ?? '$home/.pub-cache';
  if (cache == '~' || cache.startsWith('~/')) {
    cache = '$home${cache.substring(1)}';
  }
  if (pubCache != null &&
      !cache.startsWith('/') &&
      !(Platform.isWindows && RegExp(r'^[A-Za-z]:[\\/]').hasMatch(cache))) {
    cache = '$root/$cache';
  }
  final cachePath = resolved(cache);
  final shared =
      cachePath != root &&
      !cachePath.startsWith('$root${Platform.pathSeparator}');
  final cacheStat = FileStat.statSync(cachePath);
  final scope = shared
      ? 'outside this worktree (shared scope unverified)'
      : 'worktree-local';
  final cacheStep = 'ls -ld ${shellQuote(cache)}';
  if (cacheStat.type == FileSystemEntityType.notFound) {
    checks.add(
      check(
        'Pub cache',
        'unknown',
        'existing cache with verified write access',
        'configured cache does not exist: $cachePath ($scope)',
        cacheStep,
      ),
    );
  } else if (cacheStat.type != FileSystemEntityType.directory) {
    checks.add(
      check(
        'Pub cache',
        'mismatch',
        'cache path is a writable directory',
        'configured cache is not a directory: $cachePath',
        cacheStep,
      ),
    );
  } else {
    final accessible = (canWrite ?? writable)(cachePath);
    if (accessible == null) {
      checks.add(
        check(
          'Pub cache',
          'unknown',
          'existing cache with verified write access',
          'could not inspect write access for $cachePath',
          cacheStep,
        ),
      );
    } else if (!accessible) {
      checks.add(
        check(
          'Pub cache',
          'mismatch',
          'cache writable by this process',
          'not writable by this process: $cachePath ($scope)',
          cacheStep,
        ),
      );
    } else if (shared) {
      checks.add(
        check(
          'Pub cache',
          'warning',
          'shared cache may be used; cross-worktree state remains unverified',
          'writable by this process at $cachePath; $scope',
          cacheStep,
        ),
      );
    } else {
      checks.add(
        check(
          'Pub cache',
          'pass',
          'cache writable by this process',
          'writable by this process at $cachePath ($scope)',
          'No action required.',
        ),
      );
    }
  }
  return checks;
}

String formatDoctor(List<Map<String, String>> checks) {
  const labels = {
    'pass': 'PASS',
    'mismatch': 'CONFIRMED MISMATCH',
    'warning': 'UNVERIFIED WARNING',
    'unknown': 'UNKNOWN',
  };
  return checks
      .map((c) {
        final steps = c['next_step']!.split('\n');
        final next = steps.length == 1
            ? '  Next step: ${steps.single}'
            : '  Next steps:\n${steps.map((s) => '    $s').join('\n')}';
        return '${labels[c['status']]}: ${c['name']}\n'
            '  Expected: ${c['expected']}\n'
            '  Observed: ${c['observed']}\n$next';
      })
      .join('\n');
}

int execute(List<String> args) {
  if (args.isEmpty || !['status', 'preflight', 'doctor'].contains(args.first)) {
    throw const FormatException(
      'Usage: agent_worktree.dart status|preflight|doctor '
      '[--json] [--issue NUMBER]',
    );
  }
  final command = args.first;
  var json = false;
  int? issue;
  for (var i = 1; i < args.length; i++) {
    if (args[i] == '--json') {
      json = true;
    } else if (args[i] == '--issue' &&
        command == 'preflight' &&
        i + 1 < args.length) {
      issue = int.tryParse(args[++i]);
      if (issue == null || issue < 1) {
        throw const FormatException('--issue must be a positive number');
      }
    } else {
      throw FormatException('unknown argument: ${args[i]}');
    }
  }
  final repo = run([
    'git',
    'rev-parse',
    '--show-toplevel',
  ], Directory.current.path);
  final root = resolved('${repo.stdout}'.trim());
  if (command == 'doctor') {
    final checks = doctor(root);
    stdout.writeln(
      json
          ? const JsonEncoder.withIndent('  ').convert(checks)
          : 'Repository: $root\n${formatDoctor(checks)}',
    );
    return checks.any((c) => c['status'] == 'mismatch') ? 1 : 0;
  }
  if (command == 'status') {
    final worktrees = worktreeStatus(root);
    final result = {'repository': root, 'worktrees': worktrees};
    if (json) {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
    } else {
      stdout.writeln('Repository: $root');
      stdout.writeln(
        'Worktrees: ${worktrees.length} total, ${worktrees.where((w) => w['state'] == 'dirty').length} dirty, ${worktrees.where((w) => w['ready'] != true).length} not ready, ${worktrees.where((w) => ['missing', 'prunable'].contains(w['state'])).length} missing/prunable',
      );
      for (final w in worktrees) {
        final state = w['ready'] == true
            ? 'ready'
            : 'blocked: ${(w['blocked'] as List).join(', ')}';
        stdout.writeln(
          "  ${w['state']}/$state${w['locked'] != false ? ' locked' : ''}: ${w['branch']} — ${w['path']}${w['changed_files'] != 0 ? " (${w['changed_files']} changed)" : ''}",
        );
      }
    }
    return 0;
  }
  final checks = readiness(root);
  final result = <String, dynamic>{'repository': root, 'checks': checks};
  if (issue != null) {
    final target = githubTarget(root, issue);
    result.addAll({
      'target': target,
      'target_open': '${target['state']}'.toUpperCase() == 'OPEN',
      'conflicts': issueConflicts(root, issue, target),
    });
  }
  if (json) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
  } else {
    stdout.writeln('Repository: $root');
    for (final c in checks) {
      stdout.writeln(
        "${c['ok'] == true ? 'ready' : 'BLOCKED'}: ${c['name']} — "
        "${c['path']}${c['detail'] != null ? ' (${c['detail']})' : ''}",
      );
    }
    if (checks[0]['ok'] != true || checks[1]['ok'] != true) {
      stdout.writeln('Setup: $setup\nThen: $bootstrap');
    }
    if (checks[2]['ok'] != true) {
      stdout.writeln(
        'Place DevTools config at apps/auravibes_app/devtools_options.yaml',
      );
    }
    if (issue != null) {
      final target = result['target'] as Map;
      stdout.writeln(
        "Target: ${target['kind']} #${target['number']} ${target['title']} "
        "(${target['state'] ?? 'unknown'})",
      );
      if (result['target_open'] != true) {
        stdout.writeln('Stop: target is not open.');
      }
      final conflicts = result['conflicts'] as Map<String, dynamic>;
      for (final entry in conflicts.entries) {
        stdout.writeln(
          '${entry.key.replaceAll('_', ' ')}: '
          '${(entry.value as List).length} possible match(es)',
        );
        for (final match in entry.value as List) {
          if (entry.key == 'pull_requests' && match is Map) {
            final branch = match['headRefName'];
            stdout.writeln(
              "  #${match['number']} ${match['title']}"
              "${branch != null && '$branch'.isNotEmpty ? ' ($branch)' : ''}",
            );
          } else if (match is Map) {
            stdout.writeln(
              "  ${match['branch'] ?? 'unknown branch'} — ${match['path']}",
            );
          } else {
            stdout.writeln('  $match');
          }
        }
      }
      if (conflicts.values.any((v) => (v as List).isNotEmpty)) {
        stdout.writeln(
          'Stop: coordinate with matching worktree or open PR before claiming.',
        );
      }
    }
  }
  final conflicts = result['conflicts'] as Map<String, dynamic>? ?? {};
  return checks.any((c) => c['ok'] != true) ||
          result['target_open'] == false ||
          conflicts.values.any((v) => (v as List).isNotEmpty)
      ? 1
      : 0;
}

void main(List<String> args) {
  try {
    exitCode = execute(args);
  } on Object catch (error) {
    stderr.writeln(
      '${args.firstOrNull == 'doctor' ? 'Doctor' : 'Preflight'} failed: $error',
    );
    exitCode = 2;
  }
}
