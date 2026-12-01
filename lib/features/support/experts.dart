/// Expert directory (assets/data/experts.json). Generic: [ExpertType.domain]
/// lets a livestock/vet directory be added later. Pure Dart.
library;

class ExpertType {
  const ExpertType({required this.id, required this.label, required this.domain});

  factory ExpertType.fromJson(Map<String, dynamic> j) =>
      ExpertType(id: j['id'] as String, label: j['label'] as String, domain: j['domain'] as String? ?? 'crops');

  final String id;
  final String label;

  /// e.g. `crops`, `livestock`, `app`.
  final String domain;
}

class Expert {
  const Expert({
    required this.id,
    required this.type,
    required this.name,
    this.office,
    this.province,
    this.district,
    this.phone,
    this.whatsapp,
    this.email,
    this.hours,
    this.source,
  });

  factory Expert.fromJson(Map<String, dynamic> j) => Expert(
        id: j['id'] as String,
        type: j['type'] as String,
        name: j['name'] as String,
        office: j['office'] as String?,
        province: j['province'] as String?,
        district: j['district'] as String?,
        phone: j['phone'] as String?,
        whatsapp: j['whatsapp'] as String?,
        email: j['email'] as String?,
        hours: j['hours'] as String?,
        source: j['source'] as String?,
      );

  final String id;
  final String type;
  final String name;
  final String? office;
  final String? province;

  /// Null = serves the whole country.
  final String? district;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? hours;
  final String? source;
}

class ExpertDirectory {
  const ExpertDirectory({required this.types, required this.experts});

  factory ExpertDirectory.fromJson(Map<String, dynamic> j) => ExpertDirectory(
        types: [for (final t in j['types'] as List) ExpertType.fromJson((t as Map).cast<String, dynamic>())],
        experts: [for (final e in j['experts'] as List) Expert.fromJson((e as Map).cast<String, dynamic>())],
      );

  final List<ExpertType> types;
  final List<Expert> experts;

  ExpertType? type(String id) {
    for (final t in types) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Experts for [domain], the farmer's district first, then the same
  /// province, then national contacts. Optionally only one [typeId].
  List<Expert> sorted({String? district, String? province, String domain = 'crops', String? typeId}) {
    int rank(Expert e) {
      if (district != null && e.district == district) return 0;
      if (province != null && e.province == province && e.district == null) return 1;
      if (e.district == null && e.province == null) return 2;
      return 3;
    }

    final list = [
      for (final e in experts)
        if ((type(e.type)?.domain == domain || type(e.type)?.domain == 'app') && (typeId == null || e.type == typeId)) e,
    ];
    // Stable: keeps file order inside each rank.
    final indexed = list.indexed.toList()
      ..sort((a, b) {
        final r = rank(a.$2).compareTo(rank(b.$2));
        return r != 0 ? r : a.$1.compareTo(b.$1);
      });
    return [for (final (_, e) in indexed) e];
  }
}

/// wa.me needs the number in international form without + or spaces.
Uri whatsAppUri(String number, {String? text}) => Uri.https(
      'wa.me',
      '/${number.replaceAll(RegExp(r'[^0-9]'), '')}',
      text == null ? null : {'text': text},
    );
