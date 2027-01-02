import 'dart:convert';

import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:crypto/crypto.dart';

typedef CloudSharingAccount = ({String serverUrl, String accountId});

String cloudSharingAccountFingerprint(CloudSharingAccount account) => sha256
    .convert(utf8.encode(jsonEncode([account.serverUrl, account.accountId])))
    .toString();

class const VerifiedCloudAccountRevocation({
  required final Future<Client?> Function(CloudSharingAccount) loadClient,
}) {
  Future<void> call(CloudSharingAccount account) async {
    final client = await loadClient(account);
    if (client == null ||
        (await client.account.currentUser()).userId != account.accountId) {
      throw StateError('Cloud account is not verified');
    }
    await client.cloudSharing.revokeAllForAccount();
  }
}

class const RevokeCloudChatSharingUsecase({
  required final Future<List<CloudSharingAccount>> Function() loadAccounts,
  required final Future<void> Function(CloudSharingAccount) revokeAccount,
}) {
  Future<void> call() async {
    await revokeAccounts(await loadAccounts());
  }

  Future<void> revokeAccounts(List<CloudSharingAccount> accounts) async {
    Object? failure;
    StackTrace? failureStack;
    for (final account in accounts) {
      try {
        await revokeAccount(account);
      } on Object catch (error, stackTrace) {
        failure ??= error;
        failureStack ??= stackTrace;
      }
    }
    if (failure != null && failureStack != null) {
      Error.throwWithStackTrace(failure, failureStack);
    }
  }
}
