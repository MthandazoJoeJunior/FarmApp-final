// Writes disease photo credits into assets/data/crops.json and docs/IMAGE_CREDITS.md.
//   dart run tool/disease_images.dart
// Photos are openly licensed files from Wikimedia Commons (checked 2026-12-01), resized to 500 px wide.
// Seed Co photos are NOT used (no written permission).
import 'dart:convert';
import 'dart:io';

const licences = {
  'CC BY 3.0 US': 'https://creativecommons.org/licenses/by/3.0/us/',
  'CC BY 3.0': 'https://creativecommons.org/licenses/by/3.0/',
  'CC BY-SA 3.0': 'https://creativecommons.org/licenses/by-sa/3.0/',
  'CC BY-SA 4.0': 'https://creativecommons.org/licenses/by-sa/4.0/',
  'CC0': 'https://creativecommons.org/publicdomain/zero/1.0/',
  'Public domain': null,
};

// disease id -> [caption, author, licence, Commons page]
const photos = {
  'grey_leaf_spot': ['Grey leaf spot on a maize leaf', 'Daren Mueller, Iowa State University, Bugwood.org', 'CC BY 3.0 US',
      'https://commons.wikimedia.org/wiki/File:Gray_leaf_spot_Cercospora_zeae-maydis_5465607.png'],
  'northern_corn_leaf_blight': ['Northern corn leaf blight on maize', 'Chroanch', 'CC BY-SA 4.0',
      'https://commons.wikimedia.org/wiki/File:Northern_corn_leaf_blight.JPG'],
  'cob_rots': ['Gibberella ear rot on a maize cob', 'Scot Nelson', 'CC0',
      'https://commons.wikimedia.org/wiki/File:Gibberella_ear_rot_(Gibberella_zeae)_on_Corn_(Zea_mays)_at_Waimea,_Hawaii.jpg'],
  'late_blight': ['Late blight on a potato leaf', 'Mary Ann Hansen, Virginia Polytechnic Institute and State University', 'CC BY 3.0 US',
      'https://commons.wikimedia.org/wiki/File:Phytophthora_infestans_on_potato_leaf.jpg'],
  'early_blight': ['Early blight fungus (Alternaria solani) on a tomato leaf', 'Clemson University – USDA Cooperative Extension Slide Series', 'CC BY 3.0 US',
      'https://commons.wikimedia.org/wiki/File:Alternaria_solani_-_leaf_lesions.jpg'],
  'potato_scab': ['Common scab on potato tubers', 'Clemson University – USDA Cooperative Extension Slide Series, Bugwood.org', 'CC BY 3.0 US',
      'https://commons.wikimedia.org/wiki/File:Common_scab_on_potato.jpg'],
  'soyabean_rust': ['Soyabean rust on soyabean leaves', 'Reid Frederick, USDA Agricultural Research Service, Bugwood.org', 'Public domain',
      'https://commons.wikimedia.org/wiki/File:Soybean_rust_symptoms.jpg'],
  'frog_eye_leaf_spot': ['Frog eye leaf spot on a soyabean leaf', 'Maggilautaro', 'Public domain',
      'https://commons.wikimedia.org/wiki/File:Soja_Mancha_Ojo_de_Rana_MOR.jpg'],
  'wheat_rusts_mildew': ['Leaf rust on wheat leaves', 'James Kolmer', 'Public domain',
      'https://commons.wikimedia.org/wiki/File:Wheat_leaf_rust_on_wheat.jpg'],
  'bean_common_mosaic_virus': ['Bean common mosaic virus on bean leaves', 'Howard F. Schwartz, Colorado State University, Bugwood.org', 'CC BY 3.0',
      'https://commons.wikimedia.org/wiki/File:Bohnen_-_Phaseolus_-_Bean_common_mosaic_virus_(BCMV)_-_Howard_F._Schwartz.jpg'],
  'common_blight': ['Common bacterial blight on a bean leaf', 'Howard F. Schwartz, Colorado State University, Bugwood.org', 'CC BY 3.0',
      'https://commons.wikimedia.org/wiki/File:Bohnen_-_Common_bacterial_blight_of_beans,_fuscous_blight_(Xanthomonas_axonopodis_pv._phaseoli)_-_Howard_F._Schwartz,_Colorado_State_University.jpg'],
  'bean_fungal_diseases': ['Bean rust on bean leaves', 'Rasbak', 'CC BY-SA 3.0',
      'https://commons.wikimedia.org/wiki/File:Roest_op_stoksperzieboon_(Uromyces_appendiculatus_var._appendiculatus).jpg'],
};

void main() {
  final f = File('assets/data/crops.json');
  final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  final missing = <String>[];
  for (final c in j['crops'] as List) {
    for (final d in c['diseases'] as List) {
      final p = photos[d['id']];
      if (p == null) {
        (d as Map).remove('image');
        missing.add('${c['id']}: ${d['name']}');
        continue;
      }
      final asset = 'assets/images/diseases/${d['id']}.jpg';
      if (!File(asset).existsSync()) throw 'missing $asset';
      d['image'] = {
        'asset': asset,
        'caption': p[0],
        'author': p[1],
        'license': p[2],
        'license_url': licences[p[2]],
        'source_url': p[3],
        'changes': 'resized to 500 px wide',
      };
    }
  }
  f.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(j)}\n');

  final md = StringBuffer()
    ..writeln('# Image credits')
    ..writeln()
    ..writeln('Disease photos in `assets/images/diseases/` are openly licensed files from Wikimedia Commons,')
    ..writeln('resized to 500 px wide. They are shown in the app with their author and licence.')
    ..writeln('Seed Co photos are **not** used: the app needs written permission from Seed Co first.')
    ..writeln()
    ..writeln('| Disease | Photo | Author | Licence |')
    ..writeln('|---|---|---|---|');
  for (final e in photos.entries) {
    md.writeln('| ${e.key} | [${e.value[0]}](${e.value[3]}) | ${e.value[1]} | ${e.value[2]} |');
  }
  md
    ..writeln()
    ..writeln('## No suitable openly licensed photo found (2026-12-01)')
    ..writeln()
    ..writeln('These show "No photo yet". A Seed Co photo could fill them once permission is granted, or a')
    ..writeln('photo taken in Zimbabwe by AGRITEX or the Easy Farm team.')
    ..writeln()
    ..writeAll(missing.map((m) => '- $m'), '\n')
    ..writeln();
  File('docs/IMAGE_CREDITS.md').writeAsStringSync(md.toString());
  stdout.writeln('${photos.length} photos, ${missing.length} without');
}
