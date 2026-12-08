import 'package:auravibes_app/app_env_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses empty defaults for optional endpoints', () {
    expect(AppEnvConfig.auravibesServerUrl, isEmpty);
    expect(AppEnvConfig.dbHashSource, isEmpty);
  });
}
