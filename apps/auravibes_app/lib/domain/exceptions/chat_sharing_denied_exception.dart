import 'package:auravibes_app/i18n/locale_keys.dart';

final class const ChatSharingDeniedException() implements Exception {
  String get localizationKey => LocaleKeys.chat_sharing_denied;

  @override
  String toString() => localizationKey;
}
