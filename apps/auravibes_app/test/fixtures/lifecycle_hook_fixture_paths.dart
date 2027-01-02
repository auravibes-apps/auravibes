import 'dart:io';

final lifecycleHookDart = File(
  '../../.fvm/flutter_sdk/bin/cache/dart-sdk/bin/dart',
).absolute.path;
final lifecycleHookScript = File('test/fixtures/lifecycle_hook_fixture.dart')
    .absolute
    .path;
