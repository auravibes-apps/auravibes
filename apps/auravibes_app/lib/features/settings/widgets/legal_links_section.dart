import 'package:auravibes_app/features/chats/providers/chat_sharing_consent_provider.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/utils/open_system_browser.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class const LegalLinksSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext _) => const AuraCard(
    child: AuraColumn(
      children: [
        AuraText(
          child: TextLocale(LocaleKeys.settings_screen_legal_title),
          style: .heading6,
        ),
        _LegalLinkTile(
          document: 'privacy',
          titleKey: LocaleKeys.settings_screen_legal_privacy,
        ),
        _LegalLinkTile(
          document: 'terms',
          titleKey: LocaleKeys.settings_screen_legal_terms,
        ),
        _RevokeChatSharingTile(),
      ],
      spacing: .none,
      crossAxisAlignment: .start,
    ),
  );
}

class const _RevokeChatSharingTile() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AuraTile(
    child: const TextLocale(LocaleKeys.chat_sharing_revoke),
    onTap: () => _revokeSharing(context, ref.read(chatSharingConsentProvider)),
    variant: .ghost,
    identifier: 'settings_revoke_chat_sharing',
  );
}

Future<void> _revokeSharing(
  BuildContext context,
  ChatSharingConsent consent, {
  bool accountsRestored = false,
}) async {
  try {
    await consent.revokeAll(accountsRestored: accountsRestored);
    if (!context.mounted) return;
    final _ = AuraSnackBars.show(
      context: context,
      content: const TextLocale(LocaleKeys.chat_sharing_revoked),
    );
  } on CloudSharingSnapshotUnknownException {
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const TextLocale(LocaleKeys.chat_sharing_restore_title),
        content: const TextLocale(LocaleKeys.chat_sharing_restore_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const TextLocale(LocaleKeys.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const TextLocale(LocaleKeys.chat_sharing_restore_confirm),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _revokeSharing(context, consent, accountsRestored: true);
    }
  } on Object {
    if (!context.mounted) return;
    final _ = AuraSnackBars.show(
      context: context,
      content: const TextLocale(LocaleKeys.chat_sharing_revoke_error),
      variant: .error,
    );
  }
}

class const _LegalLinkTile({
  required final String document,
  required final String titleKey,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraTile(
    child: TextLocale(titleKey),
    onTap: () => _open(context),
    variant: .ghost,
    trailing: const Icon(Icons.open_in_new),
    identifier: 'settings_$document',
  );

  Future<void> _open(BuildContext context) async {
    final language = context.locale.languageCode == 'es' ? 'es' : 'en';
    try {
      await OpenSystemBrowser.call(
        .https('auravibes.me', '/$language/$document'),
      );
    } on Exception {
      if (!context.mounted) return;
      final _ = AuraSnackBars.show(
        context: context,
        content: const TextLocale(LocaleKeys.settings_screen_legal_open_error),
        variant: .error,
      );
    }
  }
}
