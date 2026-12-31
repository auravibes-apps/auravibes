import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

final _invalidCode = RegExp('[^!-~]');

bool _isUsableCode(String code, bool expired) =>
    !expired &&
    code.isNotEmpty &&
    code.length <= 2048 &&
    !code.startsWith('sk-') &&
    !_invalidCode.hasMatch(code);

// OpenRouter's no-callback flow binds the pasted code to this single verifier.
final class OpenRouterAuthorization {
  static final _random = Random.secure();
  static final _keyPattern = RegExp(r'^sk-or-[!-~]+$');

  new({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final String _verifier = base64Url
      .encode(List.generate(32, (_) => _random.nextInt(256)))
      .replaceAll('=', '');
  final Stopwatch _elapsed = Stopwatch()..start();
  bool _used = false;
  bool _cancelled = false;

  Uri get uri => Uri.https('openrouter.ai', '/auth', {
    'code_challenge': base64Url
        .encode(sha256.convert(ascii.encode(_verifier)).bytes)
        .replaceAll('=', ''),
    'code_challenge_method': 'S256',
    'key_label': 'AuraVibes',
  });

  bool get _expired => _elapsed.elapsed >= const Duration(minutes: 10);

  static bool isOpenRouter(String? providerId) => providerId == 'openrouter';

  static bool supportsOAuth(String? providerId) =>
      isOpenRouter(providerId) && !kIsWeb;

  void cancel() {
    _cancelled = true;
    _client.close();
  }

  Future<String?> exchange(String code) async {
    if (_cancelled || _used) return null;
    _used = true;
    try {
      final key = await _requestKey(code);
      if (_cancelled || _expired) return null;

      return key != null && _keyPattern.hasMatch(key) ? key : null;
    } on Exception {
      return null;
    } finally {
      _client.close();
    }
  }

  Future<String?> _requestKey(String code) async {
    if (!_isUsableCode(code, _expired)) return null;
    final response = await _send(_request(code));
    if (response.statusCode != 200) return null;
    if (jsonDecode(response.body) case {'key': final String key}) {
      return key;
    }

    return null;
  }

  http.Request _request(String code) =>
      http.Request('POST', .https('openrouter.ai', '/api/v1/auth/keys'))
        ..followRedirects = false
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({
          'code': code,
          'code_verifier': _verifier,
          'code_challenge_method': 'S256',
        });

  Future<http.Response> _send(http.Request request) async {
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));

    return await http.Response.fromStream(streamed)
        .timeout(const Duration(seconds: 30));
  }
}
