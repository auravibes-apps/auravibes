// Required: Existing thresholds and limits use numeric values.
// Required: Existing test and UI helpers keep compact return flow.
// Required: Existing code repeats lookups where extraction adds noise.
// Required: Existing helpers remain top-level for local feature use.
import 'package:auravibes_app/services/model_provider_oauth_profiles.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'add_model_provider_model.freezed.dart';

@Freezed(toStringOverride: false)
abstract class const AddModelProviderModel._() with _$AddModelProviderModel {
  const factory({
    String? name,
    String? modelId,
    String? key,
    String? url,
    @Default(false) bool useOpenRouterOAuth,
    @Default(ModelProviderAuthMode.apiKey) ModelProviderAuthMode authMode,
    @Default(false) bool isTestingConnection,
    @Default(false) bool isConnectionVerified,
    @Default(0) int verifiedModelCount,
  }) = _AddModelProviderModel;

  bool get hasUnsavedChanges => this != const AddModelProviderModel();

  bool isValid() {
    final keyError = authMode == ModelProviderAuthMode.apiKey
        ? validateKey()
        : null;

    return (keyError ?? validateName() ?? validateModelId() ?? validateUrl()) ==
        null;
  }
}

extension AddModelProviderModelValidation on AddModelProviderModel {
  String? validateName() {
    final name = this.name;
    if (name == null || name.trim().isEmpty) {
      return 'Name is required';
    }
    final trimmedName = name.trim();
    if (trimmedName.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (trimmedName.length > 50) {
      return 'Name must be less than 50 characters';
    }

    return null;
  }

  String? validateKey() {
    final key = this.key;
    if (key == null || key.trim().isEmpty) {
      return 'API key is required';
    }
    if (key.trim().length < 5) {
      return 'API key appears to be too short';
    }

    return null;
  }

  bool isValid() {
    final keyError = authMode == ModelProviderAuthMode.apiKey
        ? validateKey()
        : null;

    return (keyError ?? validateName() ?? validateModelId() ?? validateUrl()) ==
        null;
  }

  String? validateModelId() {
    final modelId = this.modelId;
    if (modelId == null) {
      return 'Please select a model provider';
    }

    return null;
  }

  String? validateUrl() {
    final url = this.url;
    if (url == null || url.trim().isEmpty) return null;

    final uri = url.trim()._parseUrl();
    if (uri == null) return 'Please enter a valid URL';

    return _validateParsedUrl(uri);
  }

  String? _validateParsedUrl(Uri uri) {
    if (!uri._hasHttpScheme) {
      return 'URL must start with http:// or https://';
    }
    if (uri.host.isEmpty) return 'Please enter a valid URL';
    if (uri.scheme == 'http' && !uri.host._isLoopbackHost) {
      return 'Remote URLs must use https://';
    }

    return null;
  }
}

extension on String {
  Uri? _parseUrl() {
    try {
      return Uri.parse(this);
    } on FormatException {
      return null;
    }
  }

  bool get _isLoopbackHost {
    final normalizedHost = toLowerCase();

    return switch (normalizedHost) {
      'localhost' || '127.0.0.1' || '::1' => true,
      _ when normalizedHost.endsWith('.localhost') => true,
      _ => false,
    };
  }
}

extension on Uri {
  bool get _hasHttpScheme =>
      hasScheme && (scheme == 'http' || scheme == 'https');
}
