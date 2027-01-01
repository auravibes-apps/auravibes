// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chatbot_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider that creates a ChatbotService without tools.
/// For title generation and similar tasks.

@ProviderFor(chatbotService)
final chatbotServiceProvider = ChatbotServiceProvider._();

/// Provider that creates a ChatbotService without tools.
/// For title generation and similar tasks.

final class ChatbotServiceProvider
    extends $FunctionalProvider<ChatbotService, ChatbotService, ChatbotService>
    with $Provider<ChatbotService> {
  /// Provider that creates a ChatbotService without tools.
  /// For title generation and similar tasks.
  ChatbotServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatbotServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatbotServiceHash();

  @$internal
  @override
  $ProviderElement<ChatbotService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChatbotService create(Ref ref) {
    return chatbotService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatbotService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatbotService>(value),
    );
  }
}

String _$chatbotServiceHash() => r'196be78d2d032aed8290229fcc734c44d0fd4f19';
