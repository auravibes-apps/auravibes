import 'package:flutter/foundation.dart';

bool chatSharingRequiresConsent({
  required bool storeMode,
  required bool isWeb,
  required TargetPlatform platform,
}) {
  if (isWeb) return false;
  if (platform == TargetPlatform.iOS) return true;
  if (!storeMode) return false;
  return switch (platform) {
    TargetPlatform.android ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    TargetPlatform.iOS ||
    TargetPlatform.linux ||
    TargetPlatform.fuchsia => false,
  };
}
