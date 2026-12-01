import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/data/models/crop.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> json(String name) =>
    jsonDecode(File('assets/data/$name.json').readAsStringSync()) as Map<String, dynamic>;

final crops = CropCatalog.fromJson(json('crops'));

bool exists(String crop, String id) => crops.byId(crop)?.problem(id) != null;

void main() {
  const documented = ['maize', 'sugar_beans', 'soyabeans', 'groundnuts', 'sorghum', 'wheat'];
  const notInDocs = ['potatoes', 'peas', 'millet', 'sunflower'];

  test('the library covers the problems listed for each documented crop', () {
    const expected = {
      'maize': [
        'grey_leaf_spot', 'phaeosphaeria_leaf_spot', 'northern_corn_leaf_blight', 'northern_corn_leaf_spot',
        'physoderma_brown_spot', 'common_rust', 'southern_rust', 'eyespot', 'common_smut', 'bacterial_stalk_rot',
        'fusarium_stalk_rot', 'gibberella_stalk_rot', 'aspergillus_ear_rot', 'fusarium_ear_rot', 'gibberella_ear_rot',
        'diplodia_ear_rot', 'penicillium_ear_rot', 'maize_streak_virus', 'maize_chlorotic_mottle_virus',
        'sugarcane_mosaic_virus', 'maize_lethal_necrosis', 'nitrogen_deficiency', 'phosphorus_deficiency',
        'potassium_deficiency', 'magnesium_deficiency', 'pinking', 'multiple_ears', 'herbicide_toxicity',
        'fall_armyworm', 'stalk_borer',
      ],
      'sugar_beans': [
        'bean_rust', 'angular_leaf_spot', 'anthracnose', 'common_blight', 'halo_blight', 'bean_common_mosaic_virus',
        'bean_root_rots', 'bean_stem_maggot', 'bean_leaf_miner', 'bean_aphids_whiteflies', 'cmr_beetle', 'bean_cutworm',
      ],
      'soyabeans': ['soyabean_rust', 'frog_eye_leaf_spot', 'red_leaf_blotch', 'soyabean_bacterial_blight', 'soyabean_downy_mildew'],
      'groundnuts': ['groundnut_leaf_spots', 'groundnut_rust', 'groundnut_rosette', 'groundnut_aphids', 'groundnut_bollworm'],
      'sorghum': [
        'sorghum_leaf_blight', 'sorghum_downy_mildew', 'sorghum_smut', 'sorghum_ergot', 'sorghum_aphids',
        'sorghum_bollworm', 'sorghum_stalk_borer', 'sorghum_shoot_fly', 'sorghum_spider_mites', 'sorghum_birds',
      ],
      'wheat': [
        'wheat_leaf_rust', 'wheat_stem_rust', 'wheat_powdery_mildew', 'wheat_fusarium_head_blight', 'wheat_take_all',
        'wheat_aphids', 'wheat_stalk_borer', 'wheat_fall_armyworm', 'quelea_birds',
      ],
    };
    for (final MapEntry(key: crop, value: ids) in expected.entries) {
      for (final id in ids) {
        expect(exists(crop, id), isTrue, reason: '$crop/$id');
      }
    }
  });

  test('every entry of a documented crop cites a docs/sources file and page', () {
    final files = crops.sources.keys.toSet();
    for (final c in documented) {
      for (final d in crops.byId(c)!.diseases) {
        expect(d.source, isNotNull, reason: '$c/${d.id}');
        for (final s in d.allSources) {
          expect(files, contains(s.file), reason: '$c/${d.id}');
          expect(s.page, greaterThan(0));
        }
      }
    }
  });

  test('crops not covered by the documents keep their content and are marked for review', () {
    for (final c in notInDocs) {
      for (final d in crops.byId(c)!.diseases) {
        expect(d.needsReview, isTrue, reason: '$c/${d.id}');
      }
    }
    expect(crops.byId('potatoes')!.problem('late_blight'), isNotNull);
  });

  test('viruses say there is no cure', () {
    for (final (c, id) in [
      ('maize', 'maize_streak_virus'),
      ('maize', 'maize_chlorotic_mottle_virus'),
      ('maize', 'sugarcane_mosaic_virus'),
      ('maize', 'maize_lethal_necrosis'),
      ('sugar_beans', 'bean_common_mosaic_virus'),
    ]) {
      expect(crops.byId(c)!.problem(id)!.noCure, isTrue, reason: id);
    }
  });

  test('thresholds are encoded (northern leaf blight: one third of leaves before pollination)', () {
    expect(crops.byId('maize')!.problem('northern_corn_leaf_blight')!.threshold, contains('one third of the leaves'));
  });

  test('every symptom tag is defined in symptoms.json', () {
    final defined = {for (final s in json('symptoms')['symptoms'] as List) (s as Map)['id']};
    for (final c in crops.crops) {
      for (final d in c.diseases) {
        for (final t in d.symptomTags) {
          expect(defined, contains(t), reason: '${c.id}/${d.id}');
        }
      }
    }
  });

  test('label map, follow-ups and crop protection only point at real library entries', () {
    for (final e in json('disease_label_map')['entries'] as List) {
      final m = e as Map;
      for (final c in m['crops'] as List) {
        expect(exists(c as String, m['disease_id'] as String), isTrue, reason: '$c/${m['disease_id']}');
      }
    }
    for (final q in json('health_followups')['questions'] as List) {
      final m = q as Map;
      for (final id in m['between'] as List) {
        if (id == 'unknown') continue;
        expect(exists(m['crop'] as String, id as String), isTrue, reason: m['id'] as String);
      }
    }
    for (final e in json('crop_protection')['entries'] as List) {
      final m = e as Map;
      expect(exists(m['crop'] as String, m['problem_id'] as String), isTrue, reason: '${m['crop']}/${m['problem_id']}');
      expect(m['registration_confirmed'], isFalse, reason: 'only an agronomist may confirm registration');
      expect(m['source_page'], isA<int>());
    }
  });

  test('endosulfan (Thiodan, Thionex) and Benlate are never shown and are flagged for review', () {
    final todo = File('docs/SEED_DATA_TODO.md').readAsStringSync();
    for (final e in json('crop_protection')['entries'] as List) {
      final m = e as Map;
      final names = (m['example_trade_names'] as List).join(' ');
      final flagged = RegExp('thiodan|thionex|benlate|endosulfan|benomyl', caseSensitive: false)
          .hasMatch('${m['active_ingredient']} $names');
      expect(m['do_not_show'] == true, flagged, reason: '${m['crop']}/${m['problem_id']}: ${m['active_ingredient']}');
    }
    for (final w in ['Thiodan', 'Thionex', 'Benlate']) {
      expect(todo, contains(w));
    }
  });

  test('the fall armyworm options from the Farmers Guide table are all there', () {
    final faw = [
      for (final e in json('crop_protection')['entries'] as List)
        if ((e as Map)['problem_id'] == 'fall_armyworm') (e['active_ingredient'] as String).toLowerCase(),
    ];
    for (final ai in [
      'indoxacarb',
      'chlorantraniliprole',
      'emamectin benzoate + acetamiprid',
      'flubendiamide',
      'chlorantraniliprole + lambda-cyhalothrin',
    ]) {
      expect(faw, contains(ai));
    }
  });

  test('expert directory: generic types, no guessed numbers', () {
    final data = json('experts');
    final types = {for (final t in data['types'] as List) (t as Map)['id']};
    expect(types, containsAll(['agritex', 'seed_company', 'plant_clinic', 'research_station']));
    for (final e in data['experts'] as List) {
      final m = e as Map;
      expect(types, contains(m['type']));
      expect(m['source'], isNotNull, reason: 'every contact says where it came from');
    }
  });
}
