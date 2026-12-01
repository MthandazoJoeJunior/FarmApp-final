import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Step 1 of the Health check: a specialist crop-disease API. Which one is a
/// config value (`DISEASE_PROVIDER`); keys live only on the server.

class Candidate {
  const Candidate(this.label, this.probability, {this.providerId});
  final String label;
  final double probability;
  final String? providerId;

  Map<String, Object?> toJson() => {'label': label, 'probability': probability, 'provider_id': providerId};
}

class DiseaseResult {
  const DiseaseResult({required this.isPlantProbability, required this.candidates, this.crops = const []});

  final double isPlantProbability;

  /// Disease, pest and healthy suggestions, best first.
  final List<Candidate> candidates;

  /// What crop the provider thinks it is.
  final List<Candidate> crops;
}

class ProviderUnavailable implements Exception {
  const ProviderUnavailable(this.message);
  final String message;
  @override
  String toString() => 'ProviderUnavailable: $message';
}

abstract class DiseaseProvider {
  String get name;

  /// Estimated cost of one identification, for the spend cap.
  double get costUsd;

  Future<DiseaseResult> identify(List<String> base64Images, {double? latitude, double? longitude});
}

/// Kindwise crop.health: POST https://crop.kindwise.com/api/v1/identification
/// with the `Api-Key` header and base64 images (OpenAPI spec:
/// https://crop.kindwise.com/api/v1/openapi.yaml, checked 2026-12-01).
class KindwiseProvider implements DiseaseProvider {
  KindwiseProvider(this.apiKey, {this.costUsd = 0, http.Client? client, this.baseUrl = 'https://crop.kindwise.com'})
      : _http = client ?? http.Client();

  final String apiKey;
  @override
  final double costUsd;
  final String baseUrl;
  final http.Client _http;

  @override
  String get name => 'kindwise';

  @override
  Future<DiseaseResult> identify(List<String> base64Images, {double? latitude, double? longitude}) async {
    final res = await _http
        .post(
          Uri.parse('$baseUrl/api/v1/identification'),
          headers: {'Api-Key': apiKey, 'content-type': 'application/json'},
          body: jsonEncode({
            'images': base64Images,
            // Rounded: ~1 km is enough for regional disease pressure.
            'latitude': ?latitude == null ? null : (latitude * 100).round() / 100,
            'longitude': ?longitude == null ? null : (longitude * 100).round() / 100,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ProviderUnavailable('Kindwise answered ${res.statusCode}');
    }
    final result = ((jsonDecode(res.body) as Map)['result'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<Candidate> suggestions(Object? section) => [
          for (final s in ((section as Map?)?['suggestions'] as List?) ?? const [])
            Candidate(
              '${(s as Map)['name']}',
              ((s['probability'] as num?) ?? 0).toDouble(),
              providerId: s['id']?.toString(),
            ),
        ];
    return DiseaseResult(
      isPlantProbability: (((result['is_plant'] as Map?)?['probability'] as num?) ?? 0).toDouble(),
      candidates: suggestions(result['disease']),
      crops: suggestions(result['crop']),
    );
  }
}

/// Plantix offers its API to partners only; there is no public specification
/// to code against. Kept as a named slot so the config value exists.
class PlantixProvider implements DiseaseProvider {
  PlantixProvider(this.apiKey);
  final String? apiKey;

  @override
  String get name => 'plantix';
  @override
  double get costUsd => 0;

  @override
  Future<DiseaseResult> identify(List<String> base64Images, {double? latitude, double? longitude}) =>
      Future.error(const ProviderUnavailable('Plantix is not wired up: it needs a partner agreement and its API spec.'));
}

class FakeDiseaseProvider implements DiseaseProvider {
  FakeDiseaseProvider({this.result = const DiseaseResult(isPlantProbability: 0.95, candidates: [])});

  DiseaseResult result;
  int calls = 0;

  @override
  String get name => 'fake';
  @override
  double get costUsd => 0.01;

  @override
  Future<DiseaseResult> identify(List<String> base64Images, {double? latitude, double? longitude}) async {
    calls++;
    return result;
  }
}
