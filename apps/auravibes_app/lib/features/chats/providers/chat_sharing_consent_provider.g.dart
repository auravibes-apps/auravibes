// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_sharing_consent_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(chatSharingPrompt)
final chatSharingPromptProvider = ChatSharingPromptProvider._();

final class ChatSharingPromptProvider
    extends
        $FunctionalProvider<
          ChatSharingPrompt,
          ChatSharingPrompt,
          ChatSharingPrompt
        >
    with $Provider<ChatSharingPrompt> {
  ChatSharingPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatSharingPromptProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatSharingPromptHash();

  @$internal
  @override
  $ProviderElement<ChatSharingPrompt> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ChatSharingPrompt create(Ref ref) {
    return chatSharingPrompt(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatSharingPrompt value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatSharingPrompt>(value),
    );
  }
}

String _$chatSharingPromptHash() => r'2f756bb6d665da40dfa22cee1280a0f1e1ef4104';

@ProviderFor(chatSharingConsent)
final chatSharingConsentProvider = ChatSharingConsentProvider._();

final class ChatSharingConsentProvider
    extends
        $FunctionalProvider<
          ChatSharingConsent,
          ChatSharingConsent,
          ChatSharingConsent
        >
    with $Provider<ChatSharingConsent> {
  ChatSharingConsentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatSharingConsentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatSharingConsentHash();

  @$internal
  @override
  $ProviderElement<ChatSharingConsent> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ChatSharingConsent create(Ref ref) {
    return chatSharingConsent(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatSharingConsent value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatSharingConsent>(value),
    );
  }
}

String _$chatSharingConsentHash() =>
    r'534a037aad0cf6f8b71e0de12b7b81c52871c0d7';
