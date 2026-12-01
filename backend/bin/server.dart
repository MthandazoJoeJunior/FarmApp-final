import 'dart:convert';
import 'dart:io';

import 'package:easy_farm_backend/easy_farm_backend.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Starts the Easy Farm backend. All settings come from environment variables
/// (see README.md); secrets are never in the app.
Future<void> main() async {
  final config = Config.fromEnv(Platform.environment);
  final log = Log();
  if (config.usingDevSecret) log.warn('dev_secret', {'message': 'Set DEVICE_TOKEN_SECRET before going live.'});

  final LlmProvider llm = switch (config.llmProvider) {
    'anthropic' when config.llmApiKey != null => AnthropicProvider(
        apiKey: config.llmApiKey!,
        model: config.llmModel,
        chatEffort: config.llmChatEffort,
        visionEffort: config.llmVisionEffort,
      ),
    'fake' => FakeLlm(),
    _ => throw StateError('LLM_PROVIDER=${config.llmProvider} needs LLM_API_KEY (or use LLM_PROVIDER=fake for local runs).'),
  };
  final DiseaseProvider disease = switch (config.diseaseProvider) {
    'kindwise' when config.kindwiseApiKey != null => KindwiseProvider(config.kindwiseApiKey!, costUsd: config.kindwiseUsdPerCall),
    'plantix' => PlantixProvider(config.plantixApiKey),
    'fake' => FakeDiseaseProvider(),
    _ => throw StateError('DISEASE_PROVIDER=${config.diseaseProvider} needs its API key (or use DISEASE_PROVIDER=fake).'),
  };

  final store = FileStore(config.dataDir);
  final pdfFile = File('${config.dataDir}/pdf_chunks.json');
  final services = Services(
    config: config,
    store: store,
    llm: llm,
    disease: disease,
    weather: WeatherProxy(base: config.openMeteoBase, ttl: config.weatherTtl),
    log: log,
    pdfChunks: pdfFile.existsSync() ? pdfDocs(jsonDecode(await pdfFile.readAsString()) as List) : const [],
  );
  final seed = config.seedContentDir;
  if (seed != null) {
    final n = await services.content.seedFrom(seed);
    if (n > 0) log.info('content_seeded', {'files': n});
  }

  final server = await io.serve(buildHandler(services), InternetAddress.anyIPv4, config.port);
  // No autoCompress: gzip would buffer the chat's Server-Sent Events.
  log.info('started', {'port': server.port, 'llm': llm.name, 'disease': disease.name});
}
