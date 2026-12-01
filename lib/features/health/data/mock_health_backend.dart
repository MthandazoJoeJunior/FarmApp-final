import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:image/image.dart' as img;

import '../domain/health_models.dart';
import '../domain/photo_quality.dart';

/// In-app stand-in for `POST /v1/vision/health` until the backend exists
/// (Prompt 8). It mirrors the backend's two steps (docs/api/vision_health.md):
///
/// 1. a [DiseaseProvider] (Kindwise crop.health or Plantix, chosen by backend
///    config) returns candidate labels with probabilities;
/// 2. a vision-capable LLM re-ranks them with the photos and context and
///    returns strict JSON, using only the candidates plus "healthy"/"unknown".
///
/// Here both steps are canned. Every response carries `"mock": true`, and the
/// app says so on screen.

class ProviderCandidate {
  const ProviderCandidate(this.label, this.probability, {this.providerId});

  final String label;
  final double probability;
  final String? providerId;

  Map<String, dynamic> toJson() => {'label': label, 'probability': probability, 'provider_id': providerId};
}

/// Step 1 on the backend. Real implementations call the provider's API with a
/// server-side key; the app never sees it.
abstract class DiseaseProvider {
  String get name;
  List<ProviderCandidate> identify(MockScenario scenario);
}

enum MockScenario { healthy, single, ambiguous, nonPlant, unmapped, unsure }

MockScenario? _scenarioByName(Object? s) => switch (s) {
      'healthy' => MockScenario.healthy,
      'single' => MockScenario.single,
      'ambiguous' => MockScenario.ambiguous,
      'non_plant' => MockScenario.nonPlant,
      'unmapped' => MockScenario.unmapped,
      'unsure' => MockScenario.unsure,
      _ => null,
    };

class CannedProvider implements DiseaseProvider {
  const CannedProvider(this.cropId);

  final String cropId;

  @override
  String get name => 'canned';

  @override
  List<ProviderCandidate> identify(MockScenario s) => switch ((s, cropId)) {
        (MockScenario.healthy, _) => const [ProviderCandidate(healthyLabel, 0.92)],
        (MockScenario.nonPlant, _) => const [],
        (MockScenario.single, 'sugar_beans') => const [
            ProviderCandidate('Common bacterial blight', 0.81, providerId: 'xanthomonas_phaseoli'),
            ProviderCandidate('Halo blight', 0.07),
          ],
        (MockScenario.single, _) => const [
            ProviderCandidate('Gray leaf spot', 0.82, providerId: 'cercospora_zeae_maydis'),
            ProviderCandidate('Northern leaf blight', 0.08, providerId: 'exserohilum_turcicum'),
          ],
        (MockScenario.ambiguous, _) => const [
            ProviderCandidate('Common rust', 0.48, providerId: 'puccinia_sorghi'),
            ProviderCandidate('Southern rust', 0.44, providerId: 'puccinia_polysora'),
          ],
        (MockScenario.unmapped, _) => const [ProviderCandidate('Maize bushy stunt', 0.66, providerId: 'mbs_phytoplasma')],
        (MockScenario.unsure, _) => const [ProviderCandidate(unknownLabel, 0.3)],
      };
}

/// Step 2 on the backend: the vision model's strict JSON. It must not invent
/// labels outside the candidates plus "healthy" and "unknown".
Map<String, dynamic> cannedVisionAnswer(MockScenario s, List<ProviderCandidate> candidates) {
  final issues = <Map<String, dynamic>>[
    for (final c in candidates)
      if (c.label != healthyLabel)
        {
          'label': c.label,
          'provider_id': c.providerId,
          'probability': c.probability,
          'severity': switch (s) {
            MockScenario.single => c.probability > 0.5 ? 'medium' : 'low',
            MockScenario.unmapped => 'medium',
            _ => 'low',
          },
          'visible_signs': switch (c.label) {
            'Gray leaf spot' => 'Long, narrow grey spots between the veins on the lower leaves.',
            'Common bacterial blight' => 'Large brown dead patches with bright yellow edges.',
            'Common rust' || 'Southern rust' => 'Small rust-coloured powdery bumps on the leaves.',
            _ => 'Discoloured, stunted leaves.',
          },
          'explanation_plain': null,
        },
  ];
  return {
    'is_plant_visible': s != MockScenario.nonPlant,
    'crop_matches': true,
    'healthy_probability': s == MockScenario.healthy ? 0.92 : 0.05,
    'issues': issues,
    'candidates': [for (final c in candidates) c.toJson()],
    'follow_up_questions': s == MockScenario.ambiguous
        ? [
            {'question': 'Are the bumps brick-red and on both sides of the leaf?', 'yes_favours': 'Common rust', 'no_favours': 'Southern rust'},
          ]
        : const [],
    'needs_expert': s == MockScenario.unmapped || s == MockScenario.unsure,
    'mock': true,
  };
}

/// Guesses a demo scenario from the first photo: almost no plant -> not a plant.
MockScenario guessScenario(Map<String, dynamic> body) {
  final images = (body['images'] as List?) ?? const [];
  if (images.isNotEmpty) {
    final decoded = img.decodeImage(base64Decode(images.first as String));
    if (decoded != null) {
      final small = img.copyResize(decoded, width: 96);
      if (plantShareOf(small) < 0.05) return MockScenario.nonPlant;
    }
  }
  return switch (body['crop']) {
    'maize' => MockScenario.ambiguous,
    'sugar_beans' => MockScenario.single,
    _ => MockScenario.unsure,
  };
}

Object? mockHealthVision(RequestOptions request) {
  final body = request.data is Map ? (request.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
  final scenario = _scenarioByName(body['mock_scenario']) ?? guessScenario(body);
  final provider = CannedProvider(body['crop'] as String? ?? '');
  return cannedVisionAnswer(scenario, provider.identify(scenario));
}

Object? mockOk(RequestOptions request) => {'ok': true, 'mock': true};
