import 'package:auravibes_app/app_env_config.dart';
import 'package:auravibes_app/features/cloud_accounts/providers/serverpod_client_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  test('uses the requested distribution mode', () {
    const mode = String.fromEnvironment('STORE_MODE', defaultValue: 'false');
    expect(AppEnvConfig.storeMode, mode == 'true');
  });

  test('uses an empty default for the database hash source', () {
    expect(AppEnvConfig.dbHashSource, isEmpty);
  });

  test('enables cloud only when a server URL is configured', () {
    expect(
      AppEnvConfig.cloudEnabled,
      AppEnvConfig.auravibesServerUrl.isNotEmpty,
    );
  });

  if (!AppEnvConfig.cloudEnabled) {
    test('local builds do not load accounts or create cloud clients', () async {
      final container = ProviderContainer(
        overrides: [
          serverpodAuthStoreProvider.overrideWith(
            (ref) => throw StateError('Cloud storage was accessed'),
          ),
        ],
      );
      addTearDown(container.dispose);
      const account = (accountId: 'saved', serverUrl: 'https://example.com');

      expect(await container.read(cloudAccountsProvider.future), isEmpty);
      expect(
        await container.read(serverpodClientForAccountProvider(account).future),
        isNull,
      );
      await expectLater(
        container.read(serverpodClientForWorkspaceProvider(account).future),
        throwsStateError,
      );
    });
  }
}
