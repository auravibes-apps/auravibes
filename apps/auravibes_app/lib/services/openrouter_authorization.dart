import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

bool requiresOpenRouterAuthorization(String? providerId) =>
    providerId == 'openrouter' &&
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.iOS;

// OpenRouter's no-callback flow binds the pasted code to this single verifier.
final class OpenRouterAuthorization {
  new({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final String _verifier = _newVerifier();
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

  void cancel() {
    _cancelled = true;
    _client.close();
  }

  Future<String?> exchange(String code) async {
    if (_cancelled || _used) return null;
    _used = true;
    try {
      if (_expired ||
          code.isEmpty ||
          code.length > 2048 ||
          code.startsWith('sk-') ||
          code.contains(RegExp('[^!-~]'))) {
        return null;
      }
      final request =
          http.Request('POST', .https('openrouter.ai', '/api/v1/auth/keys'))
            ..followRedirects = false
            ..headers['Content-Type'] = 'application/json'
            ..body = jsonEncode({
              'code': code,
              'code_verifier': _verifier,
              'code_challenge_method': 'S256',
            });
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 30));
      if (_cancelled || _expired || response.statusCode != 200) return null;
      if (jsonDecode(response.body) case {'key': final String key}) {
        if (RegExp(r'^sk-or-[!-~]+$').hasMatch(key)) return key;
      }

      return null;
    } on Exception {
      return null;
    } finally {
      _client.close();
    }
  }

  static String _newVerifier() {
    final random = Random.secure();

    return base64Url
        .encode(List.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }
}
