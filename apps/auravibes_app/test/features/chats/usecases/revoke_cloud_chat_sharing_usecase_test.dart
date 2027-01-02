import 'package:auravibes_app/features/chats/usecases/revoke_cloud_chat_sharing_usecase.dart';
import 'package:auravibes_server_client/auravibes_server_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Client extends Mock implements Client {}

class _AccountEndpoint extends Mock implements EndpointAccount {}

class _SharingEndpoint extends Mock implements EndpointCloudSharing {}

void main() {
  test('only revokes a verified account', () async {
    const account = (serverUrl: 'https://example.com', accountId: 'one');
    final client = _Client();
    final accounts = _AccountEndpoint();
    final sharing = _SharingEndpoint();
    when(() => client.account).thenReturn(accounts);
    when(() => client.cloudSharing).thenReturn(sharing);
    when(() => accounts.currentUser()).thenAnswer(
      (_) async => AccountSummary(userId: 'other', email: 'user@example.com'),
    );
    when(() => sharing.revokeAllForAccount()).thenAnswer((_) async {});
    final revoke = VerifiedCloudAccountRevocation(
      loadClient: (_) async => client,
    );

    await expectLater(revoke.call(account), throwsStateError);
    verifyNever(() => sharing.revokeAllForAccount());
    when(() => accounts.currentUser()).thenAnswer(
      (_) async => AccountSummary(userId: 'one', email: 'user@example.com'),
    );
    await revoke.call(account);
    verify(() => sharing.revokeAllForAccount()).called(1);
  });

  test('unavailable client cannot revoke an account', () async {
    final revoke = VerifiedCloudAccountRevocation(
      loadClient: (_) async => null,
    );
    await expectLater(
      revoke.call((serverUrl: 'https://example.com', accountId: 'one')),
      throwsStateError,
    );
  });

  test('attempts every account and reports a failed revocation', () async {
    final revoked = <String>[];
    final usecase = RevokeCloudChatSharingUsecase(
      loadAccounts: () async => [
        (serverUrl: 'https://one.example', accountId: 'one'),
        (serverUrl: 'https://two.example', accountId: 'two'),
      ],
      revokeAccount: (account) async {
        revoked.add(account.accountId);
        if (account.accountId == 'one') throw StateError('offline');
      },
    );

    await expectLater(usecase.call(), throwsStateError);
    expect(revoked, ['one', 'two']);
  });

  test('unavailable or signed-out account can be retried', () async {
    var available = false;
    var attempts = 0;
    final usecase = RevokeCloudChatSharingUsecase(
      loadAccounts: () async => [
        (serverUrl: 'https://example.com', accountId: 'one'),
      ],
      revokeAccount: (_) async {
        attempts++;
        if (!available)
          throw StateError('Account is unavailable or signed out');
      },
    );
    await expectLater(usecase.call(), throwsStateError);
    available = true;
    await usecase.call();
    expect(attempts, 2);
  });

  test('account enumeration failure cannot report success', () async {
    final usecase = RevokeCloudChatSharingUsecase(
      loadAccounts: () async => throw StateError('Account index unavailable'),
      revokeAccount: (_) async => fail('No account should be revoked'),
    );
    await expectLater(usecase.call(), throwsStateError);
  });
}
