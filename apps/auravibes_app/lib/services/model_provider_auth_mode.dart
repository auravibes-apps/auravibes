enum ModelProviderAuthMode {
  apiKey,
  oauth2;

  static ModelProviderAuthMode forProviderId(String? providerId) =>
      ModelProviderOAuthProfiles.isCodexProvider(providerId) ? oauth2 : apiKey;
}

abstract final class ModelProviderOAuthProfiles {
  static const providerId = 'openai-codex';
  static const displayName = 'ChatGPT plan';
  static const issuer = 'https://auth.openai.com';
  static const authorizationEndpoint =
      'https://auth.openai.com/api/accounts/authorize';
  static const tokenEndpoint =
      'https://auth.openai.com/api/accounts/oauth/token';
  static const jwksEndpoint = 'https://auth.openai.com/.well-known/jwks.json';
  static const resource = 'https://api.openai.com/v1';
  static const dynamicClientId = 'dynamic_agent_client';
  static const List<String> scopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
    'resource.invoke',
    'chatgpt.tokens.use.direct',
  ];

  static bool isCodexProvider(String? providerId) =>
      providerId == ModelProviderOAuthProfiles.providerId;
}
