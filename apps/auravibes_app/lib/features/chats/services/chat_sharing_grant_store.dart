import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class ChatSharingGrantStore({
  required this.preferences,
  required this.storageKey,
}) {
  static const _withdrawn = '@withdrawn-v1';
  static const _cloudPending = '@cloud-withdrawal-pending-v1';
  static const _cloudAccount = '@cloud-account:';
  static const _cloudKnownAccount = '@cloud-known-account:';
  static const _cloudSnapshotUnknown = '@cloud-snapshot-unknown-v1';
  final Future<SharedPreferences> preferences;
  final String storageKey;
  Future<void> _writes = Future.value();

  Future<bool> contains(String key) async {
    await _writes;
    final store = await preferences;
    await store.reload();
    return _read(store).contains(key);
  }

  Future<bool> isOptedOut() => contains(_withdrawn);

  Future<bool> isCloudWithdrawalPending() => contains(_cloudPending);

  Future<({Set<String> accounts, bool unknown})> beginCloudWithdrawal() async {
    var snapshot = (accounts: <String>{}, unknown: false);
    await _write((store) async {
      await store.reload();
      final values = _read(store);
      snapshot = (
        accounts: {
          for (final value in values)
            if (value.startsWith(_cloudAccount))
              value.substring(_cloudAccount.length)
            else if (value.startsWith(_cloudKnownAccount))
              value.substring(_cloudKnownAccount.length),
        },
        unknown: values.contains(_cloudSnapshotUnknown),
      );
      if (!await store.setStringList(storageKey, [
        _withdrawn,
        _cloudPending,
        if (!values.contains(_cloudPending) || snapshot.unknown)
          _cloudSnapshotUnknown,
        for (final value in values)
          if (value.startsWith(_cloudKnownAccount)) value,
        for (final account in snapshot.accounts) '$_cloudAccount$account',
      ])) {
        throw StateError('Unable to begin cloud sharing withdrawal');
      }
    });
    return snapshot;
  }

  Future<void> add(String key, {String? cloudAccount}) => _write((store) async {
    await store.reload();
    final existing = _read(store);
    if (cloudAccount != null && existing.contains(_cloudPending)) {
      throw StateError('Cloud sharing withdrawal is pending');
    }
    final keys = {
      ...existing,
      key,
      if (cloudAccount != null) '$_cloudKnownAccount$cloudAccount',
    };
    if (keys.length == existing.length) return;
    if (!await store.setStringList(storageKey, keys.toList())) {
      throw StateError('Unable to save chat sharing permission');
    }
  });

  Future<void> clear({
    bool cloudPending = false,
    Set<String> cloudAccounts = const {},
    bool cloudSnapshotUnknown = false,
  }) => _write((store) async {
    await store.reload();
    final knownAccounts = _read(store)
        .where((value) => value.startsWith(_cloudKnownAccount));
    if (!await store.setStringList(storageKey, [
      _withdrawn,
      ...knownAccounts,
      if (cloudPending) _cloudPending,
      if (cloudPending && cloudSnapshotUnknown) _cloudSnapshotUnknown,
      if (cloudPending)
        for (final account in cloudAccounts) '$_cloudAccount$account',
    ])) {
      throw StateError('Unable to clear chat sharing permissions');
    }
  });

  Future<void> completeCloudWithdrawal() => _write((store) async {
    await store.reload();
    final values = _read(store)
        .where(
          (value) =>
              value != _cloudPending &&
              value != _cloudSnapshotUnknown &&
              !value.startsWith(_cloudAccount) &&
              !value.startsWith(_cloudKnownAccount),
        )
        .toList();
    if (!await store.setStringList(storageKey, values)) {
      throw StateError('Unable to complete cloud sharing withdrawal');
    }
  });

  Future<void> removeDeletedCloudAccount(String account) => _write((
    store,
  ) async {
    await store.reload();
    final current = _read(store);
    final values = current
        .where(
          (value) =>
              value != '$_cloudKnownAccount$account' &&
              value != '$_cloudAccount$account',
        )
        .toList();
    if (values.length == current.length) return;
    final saved = values.isEmpty
        ? await store.remove(storageKey)
        : await store.setStringList(storageKey, values);
    if (!saved)
      throw StateError('Unable to clear deleted account sharing permissions');
  });

  List<String> _read(SharedPreferences store) {
    final values = store.getStringList(storageKey);
    if (values == null) return const [];
    final validGrant = RegExp(r'^[0-9a-f]{64}$');
    if (values.isEmpty ||
        (values.contains(_cloudPending) && !values.contains(_withdrawn)) ||
        (!values.contains(_cloudPending) &&
            (values.contains(_cloudSnapshotUnknown) ||
                values.any((value) => value.startsWith(_cloudAccount)))) ||
        values.any(
          (value) =>
              value != _withdrawn &&
              value != _cloudPending &&
              value != _cloudSnapshotUnknown &&
              !(value.startsWith(_cloudAccount) &&
                  validGrant.hasMatch(value.substring(_cloudAccount.length))) &&
              !(value.startsWith(_cloudKnownAccount) &&
                  validGrant.hasMatch(
                    value.substring(_cloudKnownAccount.length),
                  )) &&
              !validGrant.hasMatch(value),
        )) {
      throw const FormatException('Invalid chat sharing permissions');
    }
    return values;
  }

  Future<void> _write(Future<void> Function(SharedPreferences) action) async {
    final previous = _writes;
    final completion = Completer<void>();
    _writes = completion.future;
    try {
      await previous;
      await action(await preferences);
    } finally {
      completion.complete();
    }
  }
}
