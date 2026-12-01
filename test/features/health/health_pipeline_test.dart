import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:easy_farm/core/config/app_config.dart';
import 'package:easy_farm/core/network/api_client.dart';
import 'package:easy_farm/core/network/mock_backend.dart';
import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/features/health/data/health_service.dart';
import 'package:easy_farm/features/health/domain/crop_protection.dart';
import 'package:easy_farm/features/health/domain/health_interpretation.dart';
import 'package:easy_farm/features/health/domain/health_models.dart';
import 'package:easy_farm/features/health/domain/photo_quality.dart';
import 'package:easy_farm/features/health/domain/symptom_checker.dart';
import 'package:easy_farm/features/support/experts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Map<String, dynamic> asset(String name) =>
    jsonDecode(File('assets/data/$name.json').readAsStringSync()) as Map<String, dynamic>;

final crops = CropCatalog.fromJson(asset('crops'));
final labels = DiseaseLabelMap.fromJson(asset('disease_label_map'));
final followUps = FollowUpLibrary.fromJson(asset('health_followups'));
final protection = CropProtection.fromJson(asset('crop_protection'));
final maize = crops.byId('maize')!;

/// The app's own mocked backend, called the same way as the real one.
final service = ApiHealthService(
  ApiClient(const AppConfig(apiBaseUrl: '', useMocks: true), mocks: buildMockBackend()),
);

/// A leafy photo: green with texture (sharp), or a grey wall (not a plant).
Uint8List photo({bool plant = true, bool blur = false, bool dark = false, double subject = 1}) {
  var im = img.Image(width: 400, height: 300)..clear(img.ColorRgb8(150, 140, 130));
  final w = (400 * subject).round();
  for (var y = 0; y < 300; y++) {
    for (var x = 0; x < w; x++) {
      final stripe = ((x ~/ 4) + (y ~/ 4)).isEven;
      final c = plant ? (stripe ? img.ColorRgb8(40, 170, 50) : img.ColorRgb8(90, 210, 80)) : (stripe ? img.ColorRgb8(120, 120, 120) : img.ColorRgb8(200, 200, 200));
      im.setPixel(x, y, c);
    }
  }
  if (blur) im = img.gaussianBlur(im, radius: 12);
  if (dark) im = img.adjustColor(im, brightness: 0.15);
  return img.encodeJpg(im, quality: 90);
}

Future<HealthAssessment> run(String scenario, {String crop = 'maize', Map<String, bool> answers = const {}}) async {
  final d = await service.diagnose(HealthRequest(images: [photo()], cropId: crop, mockScenario: scenario));
  return assessHealth(diagnosis: d, crop: crops.byId(crop)!, labels: labels, followUps: followUps, answers: answers);
}

void main() {
  group('mocked pipeline', () {
    test('healthy leaf -> Healthy, no problems, no questions', () async {
      final a = await run('healthy');
      expect(a.level, HealthLevel.healthy);
      expect(a.ranked, isEmpty);
      expect(a.questions, isEmpty);
    });

    test('clear single disease -> grey leaf spot from crops.json, likely, Act now', () async {
      final a = await run('single');
      expect(a.top!.disease!.id, 'grey_leaf_spot');
      expect(a.top!.confidence, Confidence.likely);
      expect(a.level, HealthLevel.actNow, reason: 'likely + medium severity');
      expect(a.questions, isEmpty);
    });

    test('ambiguous two-disease case -> follow-up questions, and answers re-rank', () async {
      final a = await run('ambiguous');
      expect([for (final r in a.ranked) r.disease?.id], ['common_rust', 'southern_rust']);
      expect(a.top!.confidence, Confidence.possible);
      expect(a.questions.map((q) => q.id), contains('rust_both_sides'));
      expect(a.questions.length, lessThanOrEqualTo(3));

      final no = await run('ambiguous', answers: {'rust_both_sides': false});
      expect(no.top!.disease!.id, 'southern_rust');
      final yes = await run('ambiguous', answers: {'rust_both_sides': true, 'ai_0': true});
      expect(yes.top!.disease!.id, 'common_rust');
      expect(yes.top!.score - yes.ranked[1].score, greaterThan(closeGap));
      expect(yes.questions, isEmpty, reason: 'the answer made it clear');
    });

    test('non-plant photo -> "not a plant", nothing else', () async {
      final a = await run('non_plant');
      expect(a.level, HealthLevel.notPlant);
      expect(a.ranked, isEmpty);
    });

    test('unmapped label -> shown as possible, expert referral, listed for review', () async {
      final a = await run('unmapped');
      expect(a.top!.mapped, isFalse);
      expect(a.top!.issue.label, 'Maize bushy stunt');
      expect(a.unmapped.single.issue.label, 'Maize bushy stunt');
      expect(a.needsExpert, isTrue);
      expect(a.expertFirst, isTrue);
    });

    test('the demo mock guesses "not a plant" from a photo with no leaves', () async {
      final d = await service.diagnose(HealthRequest(images: [photo(plant: false)], cropId: 'maize'));
      expect(d.isPlantVisible, isFalse);
      expect(d.demo, isTrue, reason: 'mock answers are marked so the screen can say so');
    });

    test('other crops map through the label map (common bacterial blight on beans)', () async {
      final a = await run('single', crop: 'sugar_beans');
      expect(a.top!.disease!.id, 'common_blight');
    });
  });

  group('strict response checks', () {
    test('the vision step may not invent labels outside the provider candidates', () {
      final d = HealthDiagnosis.fromJson({
        'is_plant_visible': true,
        'healthy_probability': 0.1,
        'candidates': [
          {'label': 'Gray leaf spot', 'probability': 0.6},
        ],
        'issues': [
          {'label': 'Gray leaf spot', 'probability': 0.6, 'severity': 'medium'},
          {'label': 'Made-up blight', 'probability': 0.9, 'severity': 'high'},
          {'label': 'unknown', 'probability': 0.2},
        ],
        'follow_up_questions': [
          {'question': 'Invented?', 'yes_favours': 'Made-up blight'},
          {'question': 'Real?', 'yes_favours': 'Gray leaf spot'},
        ],
      });
      expect([for (final i in d.issues) i.label], ['Gray leaf spot', 'unknown']);
      expect(d.rejectedLabels, ['Made-up blight']);
      expect([for (final f in d.followUps) f.question], ['Real?']);
    });

    test('probabilities are clamped and bad severities become low', () {
      final i = HealthIssue.fromJson({'label': 'x', 'probability': 7, 'severity': 'extreme'});
      expect(i.probability, 1);
      expect(i.severity, Severity.low);
    });

    test('confidence is given in words', () {
      expect(confidenceFor(0.85), Confidence.likely);
      expect(confidenceFor(0.5), Confidence.possible);
      expect(confidenceFor(0.2), Confidence.unsure);
    });

    test('labels map by name, scientific name or disease id, per crop', () {
      expect(labels.diseaseIdFor('maize', 'Cercospora zeae-maydis'), 'grey_leaf_spot');
      expect(labels.diseaseIdFor('maize', 'GRAY LEAF SPOT'), 'grey_leaf_spot');
      expect(labels.diseaseIdFor('soyabeans', 'Rust'), 'soyabean_rust');
      expect(labels.diseaseIdFor('sugar_beans', 'Rust'), 'bean_rust');
      expect(labels.diseaseIdFor('maize', 'southern_rust', crop: maize), 'southern_rust');
      expect(labels.diseaseIdFor('maize', 'Maize bushy stunt', crop: maize), isNull);
    });
  });

  group('look-alikes from the guides', () {
    HealthAssessment two(String a, String b, {Map<String, bool> answers = const {}}) => assessHealth(
          diagnosis: HealthDiagnosis.fromJson({
            'is_plant_visible': true,
            'healthy_probability': 0.05,
            'issues': [
              {'label': a, 'probability': 0.45},
              {'label': b, 'probability': 0.42},
            ],
          }),
          crop: maize,
          labels: labels,
          followUps: followUps,
          answers: answers,
        );

    test('Phaeosphaeria vs herbicide damage asks about recent spraying', () {
      final a = two('phaeosphaeria_leaf_spot', 'herbicide_toxicity');
      expect(a.questions.single.id, 'phaeo_vs_herbicide');
      final sprayed = two('phaeosphaeria_leaf_spot', 'herbicide_toxicity', answers: {'phaeo_vs_herbicide': true});
      expect(sprayed.top!.disease!.id, 'herbicide_toxicity');
    });

    test('pinking vs Gibberella ear rot asks about mould', () {
      final a = two('pinking', 'gibberella_ear_rot', answers: {'pinking_vs_gibberella': false});
      expect(a.top!.disease!.id, 'pinking');
    });

    test('northern leaf blight alone, unsure -> asks whether it is cigar-shaped (vs scorch)', () {
      final a = assessHealth(
        diagnosis: HealthDiagnosis.fromJson({
          'is_plant_visible': true,
          'healthy_probability': 0.2,
          'issues': [
            {'label': 'Northern leaf blight', 'probability': 0.35},
          ],
        }),
        crop: maize,
        labels: labels,
        followUps: followUps,
      );
      expect(a.questions.map((q) => q.id), contains('nclb_vs_scorch'));
    });
  });

  group('crop protection', () {
    test('fall armyworm: active ingredients only, no trade names until registration is confirmed', () {
      final faw = protection.forProblem('maize', 'fall_armyworm');
      expect(faw.length, greaterThanOrEqualTo(5));
      expect(faw.every((o) => o.visibleTradeNames.isEmpty), isTrue);
      expect(faw.first.timingNote, contains('2–3 weeks'));
    });

    test('endosulfan and Benlate are never offered', () {
      final all = [
        for (final c in crops.crops)
          for (final d in c.diseases) ...protection.forProblem(c.id, d.id, partOf: d.partOf),
      ];
      expect(all.where((o) => RegExp('endosulfan|benomyl', caseSensitive: false).hasMatch(o.activeIngredient)), isEmpty);
    });

    test('a single ear rot falls back to the cob rots group', () {
      final ear = maize.problem('gibberella_ear_rot')!;
      expect(protection.forProblem('maize', ear.id, partOf: ear.partOf), isEmpty,
          reason: 'the only cob-rot product is endosulfan, which is hidden');
    });
  });

  group('photo quality (on the phone, before upload)', () {
    test('a sharp, bright leaf passes', () {
      final q = checkPhotoQuality(photo());
      expect(q.problems, isEmpty, reason: 'sharpness ${q.sharpness}, brightness ${q.brightness}, plant ${q.plantShare}');
    });

    test('blurry', () => expect(checkPhotoQuality(photo(blur: true)).problems, contains(PhotoProblem.blurry)));

    test('too dark', () => expect(checkPhotoQuality(photo(dark: true)).problems, contains(PhotoProblem.dark)));

    test('plant too small in the picture', () {
      expect(checkPhotoQuality(photo(subject: 0.05)).problems, contains(PhotoProblem.tooSmall));
      expect(checkPhotoQuality(photo(plant: false)).problems, contains(PhotoProblem.tooSmall));
    });
  });

  group('offline symptom checker', () {
    final symptoms = SymptomCatalog.fromJson(asset('symptoms'));

    test('brick-red bumps on maize -> common rust first', () {
      final m = matchSymptoms(maize, {'leaf_pustules_brick_red'});
      expect(m.first.disease.id, 'common_rust');
    });

    test('more matching symptoms rank higher', () {
      final m = matchSymptoms(maize, {'leaf_cigar_lesions', 'leaf_grey_dried_whole'});
      expect(m.first.disease.id, 'northern_corn_leaf_blight');
      expect(m.first.matched, 2);
    });

    test('only symptoms that some problem of the crop has are offered', () {
      final ids = {for (final s in symptoms.forCrop(crops.byId('soyabeans')!)) s.id};
      expect(ids, contains('leaf_frogeye'));
      expect(ids, isNot(contains('galls_smut')));
    });
  });

  group('expert directory', () {
    final dir = ExpertDirectory.fromJson(asset('experts'));

    test('district first, then national contacts', () {
      final extra = ExpertDirectory(types: dir.types, experts: [
        ...dir.experts,
        const Expert(id: 'x', type: 'agritex', name: 'AGRITEX Mazowe', district: 'Mazowe', province: 'Mashonaland Central'),
        const Expert(id: 'y', type: 'agritex', name: 'AGRITEX Gweru', district: 'Gweru'),
      ]);
      final list = extra.sorted(district: 'Mazowe');
      expect(list.first.id, 'x');
      expect(list.last.id, 'y');
    });

    test('a livestock domain does not mix into the crop list', () {
      final d = ExpertDirectory(types: [
        ...dir.types,
        const ExpertType(id: 'vet', label: 'Veterinary officer', domain: 'livestock'),
      ], experts: [
        ...dir.experts,
        const Expert(id: 'v', type: 'vet', name: 'Vet'),
      ]);
      expect(d.sorted().map((e) => e.id), isNot(contains('v')));
      expect(d.sorted(domain: 'livestock').map((e) => e.id), contains('v'));
    });

    test('WhatsApp link uses the international number without + or spaces', () {
      expect(whatsAppUri('+263 77 123 4567', text: 'Hi').toString(), 'https://wa.me/263771234567?text=Hi');
    });
  });

  test('no API key or secret anywhere in the Flutter code or bundled data', () {
    final pattern = RegExp(
      r'(api[_-]?key\s*[:=]\s*["' "'" r']\w{8,}|AIza[0-9A-Za-z_\-]{20,}|sk-[A-Za-z0-9]{20,}|Bearer\s+[A-Za-z0-9\-_.]{20,}|x-api-key|Api-Key\s*:)',
      caseSensitive: false,
    );
    final files = [
      ...Directory('lib').listSync(recursive: true),
      ...Directory('assets/data').listSync(recursive: true),
      File('pubspec.yaml'),
    ].whereType<File>().where((f) => f.path.endsWith('.dart') || f.path.endsWith('.json') || f.path.endsWith('.yaml'));
    for (final f in files) {
      expect(pattern.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
