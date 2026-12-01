// Builds data/pdf_chunks.json from the PDFs in ../docs/sources for the chat's
// document search: ~500-word chunks, each with file name, title and PDF page.
// Needs `pdftotext` (poppler). The PDFs and the index are third-party
// copyright: keep them on the server, never in the app or in git.
//
//   dart run tool/build_pdf_index.dart [sourcesDir] [outFile]
import 'dart:convert';
import 'dart:io';

const titles = {
  'Agronomy-Manual.pdf': 'Seed Co Farmers Guide – Grain Crops',
  'Seedco.pdf': 'Seed Co Maize Growers Guide',
  'Maize Disease.pdf': "Maize Diseases and Nutrient Deficiencies – A Farmer's Guide",
  'Sugar beans.pdf': 'Sugar Bean Agronomy Manual',
  'wheat.pdf': 'Seed Co Wheat Growers Guide',
  'wheat 2.pdf': 'Seed Co wheat variety brochure',
};

Future<void> main(List<String> args) async {
  final dir = args.isNotEmpty ? args[0] : '../docs/sources';
  final out = args.length > 1 ? args[1] : 'data/pdf_chunks.json';
  final chunks = <Map<String, Object>>[];
  for (final MapEntry(key: file, value: title) in titles.entries) {
    final path = '$dir/$file';
    if (!File(path).existsSync()) {
      stderr.writeln('missing $path');
      continue;
    }
    for (var page = 1; page < 500; page++) {
      final r = await Process.run('pdftotext', ['-layout', '-f', '$page', '-l', '$page', path, '-']);
      if (r.exitCode != 0) break;
      final words = '${r.stdout}'.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      if (words.length < 15) continue; // picture-only pages
      for (var i = 0; i < words.length; i += 500) {
        chunks.add({'file': file, 'title': title, 'page': page, 'text': words.sublist(i, (i + 500).clamp(0, words.length)).join(' ')});
      }
    }
  }
  await File(out).parent.create(recursive: true);
  await File(out).writeAsString(jsonEncode(chunks));
  stdout.writeln('${chunks.length} chunks -> $out');
}
