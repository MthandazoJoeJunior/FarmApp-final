/// Build-time configuration, read from `--dart-define` values.
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://proxy.example.org --dart-define=USE_MOCKS=false
/// ```
///
/// Never put API keys or secrets here: paid AI and weather calls go through the
/// Easy Farm backend proxy, which holds the keys.
class AppConfig {
  const AppConfig({required this.apiBaseUrl, required this.useMocks, this.weatherViaBackend = false});

  /// Values from `--dart-define`. [useMocks] defaults to true until the proxy exists.
  factory AppConfig.fromEnvironment() => const AppConfig(
        apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
        useMocks: bool.fromEnvironment('USE_MOCKS', defaultValue: true),
        weatherViaBackend: bool.fromEnvironment('WEATHER_VIA_BACKEND'),
      );

  /// Base URL of the Easy Farm backend proxy. Empty when not configured.
  final String apiBaseUrl;

  /// When true, network calls are answered by local mock responses.
  final bool useMocks;

  bool get hasApiBaseUrl => apiBaseUrl.isNotEmpty;

  /// Fetch weather through the backend's cache (GET /v1/weather) instead of
  /// Open-Meteo directly. Needs the backend; off by default.
  final bool weatherViaBackend;

  /// Talking to the real Easy Farm backend.
  bool get live => !useMocks && hasApiBaseUrl;
}
