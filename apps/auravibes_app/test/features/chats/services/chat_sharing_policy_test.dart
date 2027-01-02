import 'package:auravibes_app/features/chats/usecases/chat_sharing_policy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('selects platform rules with web before host OS', () {
    for (final platform in TargetPlatform.values) {
      for (final storeMode in [false, true]) {
        expect(
          chatSharingRequiresConsent(
            storeMode: storeMode,
            isWeb: true,
            platform: platform,
          ),
          isFalse,
        );
        final expected =
            platform == TargetPlatform.iOS ||
            (storeMode &&
                {
                  TargetPlatform.android,
                  TargetPlatform.macOS,
                  TargetPlatform.windows,
                }.contains(platform));
        expect(
          chatSharingRequiresConsent(
            storeMode: storeMode,
            isWeb: false,
            platform: platform,
          ),
          expected,
          reason: '$platform, storeMode=$storeMode',
        );
      }
    }
  });
}
