/// Build-time configuration, read from `--dart-define` values.
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://proxy.example.org --dart-define=USE_MOCKS=false
/// ```
///
/// Never put API keys or secrets here: paid AI and weather calls go through the
/// Easy Farm backend proxy, which holds the keys.
class AppConfig {
  const AppConfig({required this.apiBaseUrl, required this.useMocks});

  /// Values from `--dart-define`. [useMocks] defaults to true until the proxy exists.
  factory AppConfig.fromEnvironment() => const AppConfig(
        apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
        useMocks: bool.fromEnvironment('USE_MOCKS', defaultValue: true),
      );

  /// Base URL of the Easy Farm backend proxy. Empty when not configured.
  final String apiBaseUrl;

  /// When true, network calls are answered by local mock responses.
  final bool useMocks;

  bool get hasApiBaseUrl => apiBaseUrl.isNotEmpty;
}
