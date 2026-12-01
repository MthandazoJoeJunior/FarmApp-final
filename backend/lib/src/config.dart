/// Server settings, read from environment variables. Secrets (API keys, the
/// device-token secret, the admin token) come only from here, never from the app.
class Config {
  Config({
    this.port = 8080,
    this.dataDir = 'data',
    this.seedContentDir,
    this.llmProvider = 'anthropic',
    this.llmModel = 'claude-opus-5-5',
    this.llmApiKey,
    this.llmChatEffort = 'low',
    this.llmVisionEffort = 'medium',
    this.llmInputUsdPerMTok = 4,
    this.llmOutputUsdPerMTok = 20,
    this.diseaseProvider = 'kindwise',
    this.kindwiseApiKey,
    this.kindwiseUsdPerCall = 0,
    this.plantixApiKey,
    this.deviceTokenSecret = 'dev-only-secret-change-me',
    this.adminToken,
    this.scansPerDay = 20,
    this.chatPerDay = 100,
    this.weatherPerDay = 300,
    this.monthlySpendCapUsd = 100,
    this.alertWebhookUrl,
    this.openMeteoBase = 'https://api.open-meteo.com',
    this.weatherTtl = const Duration(hours: 3),
  });

  factory Config.fromEnv(Map<String, String> env) {
    double d(String k, double def) => double.tryParse(env[k] ?? '') ?? def;
    int i(String k, int def) => int.tryParse(env[k] ?? '') ?? def;
    String? s(String k) => (env[k]?.trim().isEmpty ?? true) ? null : env[k]!.trim();
    return Config(
      port: i('PORT', 8080),
      dataDir: s('DATA_DIR') ?? 'data',
      seedContentDir: s('SEED_CONTENT_DIR'),
      llmProvider: s('LLM_PROVIDER') ?? 'anthropic',
      llmModel: s('LLM_MODEL') ?? 'claude-opus-5-5',
      llmApiKey: s('LLM_API_KEY') ?? s('ANTHROPIC_API_KEY'),
      llmChatEffort: s('LLM_CHAT_EFFORT') ?? 'low',
      llmVisionEffort: s('LLM_VISION_EFFORT') ?? 'medium',
      llmInputUsdPerMTok: d('LLM_INPUT_USD_PER_MTOK', 4),
      llmOutputUsdPerMTok: d('LLM_OUTPUT_USD_PER_MTOK', 20),
      diseaseProvider: s('DISEASE_PROVIDER') ?? 'kindwise',
      kindwiseApiKey: s('KINDWISE_API_KEY'),
      kindwiseUsdPerCall: d('KINDWISE_USD_PER_CALL', 0),
      plantixApiKey: s('PLANTIX_API_KEY'),
      deviceTokenSecret: s('DEVICE_TOKEN_SECRET') ?? 'dev-only-secret-change-me',
      adminToken: s('ADMIN_TOKEN'),
      scansPerDay: i('SCANS_PER_DAY', 20),
      chatPerDay: i('CHAT_PER_DAY', 100),
      weatherPerDay: i('WEATHER_PER_DAY', 300),
      monthlySpendCapUsd: d('MONTHLY_SPEND_CAP_USD', 100),
      alertWebhookUrl: s('ALERT_WEBHOOK_URL'),
      openMeteoBase: s('OPEN_METEO_BASE') ?? 'https://api.open-meteo.com',
    );
  }

  final int port;

  /// Counters, spend, consented photos, feedback and published content.
  final String dataDir;

  /// The app's assets/data folder: copied in as content version 1 on first start.
  final String? seedContentDir;

  /// `anthropic` (default) or `fake` (local development, no key).
  final String llmProvider;
  final String llmModel;
  final String? llmApiKey;
  final String llmChatEffort;
  final String llmVisionEffort;

  /// Used to estimate spend from token usage (default: Claude Opus 5.5 list prices).
  final double llmInputUsdPerMTok;
  final double llmOutputUsdPerMTok;

  /// `kindwise`, `plantix` or `fake`.
  final String diseaseProvider;
  final String? kindwiseApiKey;
  final double kindwiseUsdPerCall;
  final String? plantixApiKey;

  final String deviceTokenSecret;

  /// Required for /admin; the admin API is off when unset.
  final String? adminToken;

  final int scansPerDay;
  final int chatPerDay;
  final int weatherPerDay;
  final double monthlySpendCapUsd;

  /// Optional: POSTed a JSON message at 80% and 100% of the monthly cap.
  final String? alertWebhookUrl;
  final String openMeteoBase;
  final Duration weatherTtl;

  bool get usingDevSecret => deviceTokenSecret == 'dev-only-secret-change-me';
}
