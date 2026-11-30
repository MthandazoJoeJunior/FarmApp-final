import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/data/models/region.dart';
import 'package:easy_farm/data/repositories/crop_repository.dart';
import 'package:easy_farm/data/repositories/region_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CropCatalog crops;
  late RegionCatalog regions;

  setUpAll(() async {
    crops = await CropRepository(rootBundle).load();
    regions = await RegionRepository(rootBundle).load();
  });

  group('crops.json', () {
    test('has all 10 crops', () {
      expect(
        crops.crops.map((c) => c.id).toSet(),
        {
          'maize', 'wheat', 'sorghum', 'millet', 'groundnuts',
          'soyabeans', 'sugar_beans', 'sunflower', 'peas', 'potatoes',
        },
      );
    });

    test('every crop keeps its guide content', () {
      for (final crop in crops.crops) {
        expect(crop.generalGuide.sections, isNotEmpty, reason: crop.id);
        for (final guide in [crop.generalGuide, ...crop.regionalGuides.values]) {
          expect(guide.title, isNotEmpty, reason: crop.id);
          for (final s in guide.sections) {
            expect(s.title, isNotEmpty, reason: crop.id);
            expect(s.body, isNotEmpty, reason: '${crop.id} / ${s.title}');
          }
        }
      }
    });

    test('maize keeps the original disease text', () {
      final maize = crops.byId('maize')!;
      final disease = maize.guideFor('I').sections.firstWhere((s) => s.title == 'Disease Control');
      expect(disease.body, contains('Grey Leaf Spot'));
      expect(maize.diseases.map((d) => d.id), contains('northern_corn_leaf_blight'));
    });

    test('diseases have id and name', () {
      for (final crop in crops.crops) {
        for (final d in crop.diseases) {
          expect(d.id, isNotEmpty);
          expect(d.name, isNotEmpty);
        }
      }
    });

    test('every agronomy fact cites a known source file and page', () {
      final facts = [
        ...crops.soilAndLime.facts,
        for (final c in crops.crops) ...[
          ...c.varieties,
          for (final name in Agronomy.fieldNames) ...c.agronomy[name],
        ],
      ];
      expect(facts, isNotEmpty);
      for (final f in facts) {
        expect(crops.sources.keys, contains(f.source.file), reason: f.text);
        expect(f.source.page, greaterThan(0), reason: f.text);
      }
    });

    test('crops not covered by the Seed Co documents are flagged for review', () {
      for (final id in ['millet', 'sunflower', 'peas', 'potatoes']) {
        expect(crops.byId(id)!.needsAgronomistReview, isTrue, reason: id);
      }
      for (final id in ['maize', 'sorghum', 'soyabeans', 'groundnuts', 'sugar_beans', 'wheat']) {
        expect(crops.byId(id)!.needsAgronomistReview, isFalse, reason: id);
      }
    });

    test('all image assets exist', () {
      for (final crop in crops.crops) {
        for (final path in [crop.image, crop.generalGuide.image, ...crop.regionalGuides.values.map((g) => g.image)]) {
          expect(File(path).existsSync(), isTrue, reason: path);
        }
      }
    });
  });

  group('regions.json', () {
    test('has all regions', () {
      expect(regions.regions.map((r) => r.id), ['I', 'IIA', 'IIB', 'III', 'IV', 'V']);
    });

    test('keeps the original recommendations', () {
      List<String> recs(String id) => regions.byId(id)!.recommendations.map((r) => r.cropId).toList();
      expect(recs('I'), ['maize', 'potatoes', 'peas']);
      expect(recs('IIA'), ['wheat', 'maize', 'groundnuts', 'sorghum', 'soyabeans']);
      expect(recs('IIB'), recs('IIA'));
      expect(recs('III'), ['maize', 'groundnuts', 'sunflower']);
      expect(recs('IV'), ['maize', 'sorghum', 'millet']);
      expect(recs('V'), ['maize', 'millet', 'sorghum']);
    });

    test('rainfall ranges match the natural regions', () {
      expect(regions.byId('I')!.rainfallMinMm, 1000);
      expect(regions.byId('IIA')!.rainfallMaxMm, 1000);
      expect(regions.byId('III')!.rainfallMinMm, 650);
      expect(regions.byId('IV')!.rainfallMaxMm, 650);
      expect(regions.byId('V')!.rainfallMaxMm, 450);
    });

    test('every recommendation has a crop, a regional guide and a card image', () {
      for (final region in regions.regions) {
        for (final rec in region.recommendations) {
          final crop = crops.byId(rec.cropId);
          expect(crop, isNotNull, reason: rec.cropId);
          expect(crop!.regionalGuides.keys, contains(region.guideKey), reason: '${region.id}/${rec.cropId}');
          expect(File(rec.cardImage).existsSync(), isTrue, reason: rec.cardImage);
        }
      }
    });

    test('provinces list every region they span instead of one guess', () {
      expect(regions.provinces, hasLength(10));
      List<String> ids(String p) => regions.regionsInProvince(p).map((r) => r.id).toList();
      // The old app mapped Masvingo to Region I; it has no Region I land.
      expect(ids('Masvingo'), ['III', 'IV', 'V']);
      expect(ids('Manicaland'), contains('I'));
      expect(ids('Bulawayo'), ['IV']);
      for (final p in regions.provinces) {
        expect(p.regionIds, isNotEmpty, reason: p.name);
        for (final id in p.regionIds) {
          expect(regions.byId(id), isNotNull, reason: '${p.name} → $id');
        }
      }
    });

    test('planting months are valid where given', () {
      for (final c in crops.crops) {
        for (final f in c.agronomy.plantingMonths) {
          expect(f.months, isNotEmpty, reason: c.id);
          expect(f.months.every((m) => m >= 1 && m <= 12), isTrue, reason: c.id);
        }
      }
    });
  });
}
