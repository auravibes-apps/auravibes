class const AppEnvConfig._() {
  static const dbHashSource = String.fromEnvironment('DB_HASH_SOURCE');

  static const auravibesServerUrl = String.fromEnvironment(
    'AURAVIBES_SERVER_URL',
  );

  static const cloudEnabled = auravibesServerUrl != '';
}
