import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../crop_guides/calculators/farm_calculators.dart';

/// In-app stand-in for `POST /v1/chat` (Server-Sent Events) until the Easy Farm
/// backend exists (Prompt 8). It does NOT call a model: it recognises a few
/// questions the documents answer well and replies with checked text, so the
/// chat can be built and tested. Every reply is marked `"mock": true` and the
/// chat labels it as a demo answer. The real grounding and guardrails are
/// described in docs/CHAT.md.

typedef MockReply = ({String text, List<Map<String, String>> actions, List<String> sources});

Map<String, String> _route(String route, String label) => {'type': 'route', 'route': route, 'label': label};

final _guide = {
  'maize': _route('/crops/maize', 'Open maize guide'),
  'soyabeans': _route('/crops/soyabeans', 'Open soyabean guide'),
  'groundnuts': _route('/crops/groundnuts', 'Open groundnut guide'),
  'wheat': _route('/crops/wheat', 'Open wheat guide'),
};
final _forecast = _route('/weather', 'See 16-day forecast');
final _seedPicks = _route('/crops/variety-finder', 'Seed picks for my farm');
final _agritex = _route('/more/contacts', 'Contact AGRITEX');
final _healthCheck = _route('/scan/health', 'Open Health check');

bool _has(String q, List<String> words) => words.any(q.contains);

double? _num(RegExpMatch? m) => m == null ? null : double.tryParse(m.group(1)!.replaceAll(',', '.'));

/// "1.5", "15", "0.113": up to 3 decimals, no trailing zeros, halves rounded up.
String _fmt(double v) =>
    (v + 1e-9).toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');

MockReply mockChatReply(Map<String, dynamic> body) {
  final messages = (body['messages'] as List?) ?? const [];
  final last = messages.lastWhere((m) => (m as Map)['role'] == 'user', orElse: () => const {'content': ''}) as Map;
  final q = (last['content'] as String? ?? '').toLowerCase();
  final ctx = (body['context'] as Map?)?.cast<String, dynamic>() ?? const {};
  final region = ctx['region_name'] as String? ?? 'your region';

  // Pesticide doses: never give numbers that are not in Easy Farm's content.
  if (_has(q, ['dose', 'ml per', 'how much insecticide', 'how much fungicide', 'how much pesticide', 'how much poison'])) {
    return (
      text: 'I can\'t give a pesticide dose. Use the rate printed on the label of a product registered in Zimbabwe '
          'for your crop and pest, and wear protective clothing. Your AGRITEX officer can help you choose a product.',
      actions: [_agritex],
      sources: ['rule:no_doses'],
    );
  }

  if (_has(q, ['knapsack', 'l/ha', 'litres per hectare', 'liters per hectare'])) {
    final rate = _num(RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:l|litres?|liters?)\s*/\s*ha').firstMatch(q));
    final tank = _num(RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:l|litres?|liters?)\s*knapsack').firstMatch(q)) ??
        _num(RegExp(r'knapsack\D{0,12}(\d+(?:[.,]\d+)?)\s*(?:l|litres?|liters?)').firstMatch(q)) ??
        16;
    if (rate == null) {
      return (
        text: 'Tell me the rate on your product label (for example "1.5 L/ha") and your knapsack size, and I will work '
            'out the amount per knapsack. Easy Farm never guesses a rate.',
        actions: [_guide['maize']!],
        sources: ['calculator:knapsack'],
      );
    }
    const water = 200.0;
    final perTank = productPerTank(labelRatePerHa: rate, knapsacksPerHa: knapsacksPerHa(sprayVolumeLPerHa: water, tankSizeL: tank));
    return (
      text: 'Using your label rate of ${_fmt(rate)} L/ha, a ${_fmt(tank)} L knapsack and about ${water.round()} L of water '
          'per hectare: ${_fmt(rate)} × ${_fmt(tank)} ÷ ${water.round()} = ${_fmt(perTank)} L '
          '(about ${(perTank * 1000 + 1e-6).round()} mL) per knapsack.\n\n'
          'Check your own water per hectare by calibrating the sprayer, and change the numbers in the knapsack '
          'calculator in the crop guide. Always follow the label.',
      actions: [_guide['maize']!],
      sources: ['calculator:knapsack', 'faq:knapsack_mix'],
    );
  }

  if (_has(q, ['basal']) && _has(q, ['maize', 'mealie', 't/ha', 'tonnes', 'tons'])) {
    return (
      text: 'For about 5 t/ha the Seed Co table gives 100–250 kg/ha of basal (e.g. 7:14:7) for 3–5 t/ha and '
          '250–350 kg/ha for 5–8 t/ha. So start at about 250 kg/ha (5 bags of 50 kg). Use less after a drought, '
          'with manure or ash, or after a legume. A soil test gives the best rate.\n\nSource: Seed Co Maize Growers Guide, p. 3',
      actions: [_guide['maize']!],
      sources: ['crops:maize.basal_fertilizer', 'faq:maize_basal_5t'],
    );
  }

  if (_has(q, ['inoculat', 'rhizobium'])) {
    return (
      text: '1. Spread 100 kg of seed on a clean plastic sheet, in the shade.\n'
          '2. Mix 100 g of inoculant, 1 litre of water and 50 g of sugar; stir for 30 seconds.\n'
          '3. Sprinkle it on the seed and turn the seed until it looks shiny wet.\n'
          '4. Plant at once into cool, moist soil and cover the seed.\n\nSource: Seed Co Farmers Guide – Grain Crops, p. 35',
      actions: [_guide['soyabeans']!],
      sources: ['crops:soyabeans.basal_fertilizer', 'faq:soya_inoculate'],
    );
  }

  if (_has(q, ['gypsum'])) {
    return (
      text: 'Put gypsum on at flowering, 7–8 weeks after planting: 250 kg/ha broadcast over the plants, half first and '
          'the other half 2 weeks later. Groundnuts need calcium at pegging or many shells stay empty.\n\n'
          'Source: Seed Co Farmers Guide – Grain Crops, p. 41',
      actions: [_guide['groundnuts']!],
      sources: ['crops:groundnuts.top_dressing', 'faq:groundnut_gypsum'],
    );
  }

  if (_has(q, ['wheat']) && _has(q, ['stop', 'last irrigation', 'stop irrigat'])) {
    return (
      text: 'Stop irrigating when the neck just below the ear (the peduncle) turns yellow: the crop is then '
          'physiologically mature.\n\nSource: Seed Co Wheat Growers Guide, p. 5',
      actions: [_guide['wheat']!],
      sources: ['crops:wheat.critical_stages', 'faq:wheat_stop_irrigation'],
    );
  }

  if (_has(q, ['armyworm', 'faw'])) {
    return (
      text: 'Start checking 2–3 weeks after planting. Look in the funnel for ragged holes and sawdust-like droppings. '
          'Spray early while the caterpillars are small, with a product registered in Zimbabwe for fall armyworm on '
          'maize. Follow the label rate and wear protective clothing.\n\nSource: Seed Co Maize Growers Guide, p. 17',
      actions: [_healthCheck, _guide['maize']!, _agritex],
      sources: ['crops:maize.fall_armyworm', 'faq:fall_armyworm_control'],
    );
  }

  if (_has(q, ['top-dress', 'top dress', 'topdress'])) {
    return (
      text: 'Top-dress maize with ammonium nitrate or urea when it is 4–6 weeks old, on moist soil. On sandy soil split '
          'it: half at 4 weeks, half at 7 weeks.\n\nSource: Seed Co Maize Growers Guide, p. 17',
      actions: [_guide['maize']!, _forecast],
      sources: ['crops:maize.top_dressing', 'faq:maize_topdress_when'],
    );
  }

  if (_has(q, ['seed', 'variety', 'hybrid']) && _has(q, ['late', 'which', 'best', 'suit'])) {
    return (
      text: 'For a late start pick an early-maturing hybrid (ultra-early or very early), so the crop finishes before '
          'the rains end in $region. Always buy new certified seed. "Seed picks for my farm" ranks the varieties for '
          'your region and planting date.',
      actions: [_seedPicks],
      sources: ['seeds:recommender'],
    );
  }

  if (_has(q, ['plant']) && _has(q, ['time', 'now', 'when', 'should i'])) {
    final status = (ctx['planting_status'] as Map?)?.cast<String, dynamic>() ?? const {};
    final crop = status.containsKey('maize') ? 'maize' : (status.keys.isEmpty ? 'maize' : status.keys.first);
    final signal = status[crop] as String?;
    return (
      text: signal == null
          ? 'Set your farm location so I can check the rain for $region. As a rule, plant after at least 25 mm of '
              'rain has fallen and the soil is wet to a hoe\'s depth.'
          : 'For $crop in $region the app says: $signal. Check the 16-day forecast before you plant.',
      actions: [_forecast, ?_guide[crop]],
      sources: ['weather_rules:planting', 'crops:$crop.planting_window'],
    );
  }

  final farming = _has(q, [
    'crop', 'plant', 'seed', 'maize', 'soy', 'bean', 'wheat', 'sorghum', 'millet', 'groundnut', 'sunflower', 'potato',
    'pea', 'fertili', 'rain', 'weather', 'pest', 'disease', 'weed', 'harvest', 'soil', 'farm', 'market', 'sell', 'price',
    'cattle', 'irrigat', 'spray', 'lime', 'manure', 'yield',
  ]);
  if (!farming) {
    return (
      text: 'I can help with farming, weather, markets and farm life. Ask me about your crops, planting, fertiliser, '
          'pests or the weather on your farm.',
      actions: const [],
      sources: const [],
    );
  }
  return (
    text: 'This is a demo answer: the Easy Farm Assistant is not connected yet. Try the crop guides, or ask your '
        'AGRITEX officer.',
    actions: [_guide['maize']!, _agritex],
    sources: const [],
  );
}

/// The reply as an SSE byte stream, a few words per event, with small pauses
/// so the text appears as it arrives.
ResponseBody sseFor(MockReply reply, {Duration pause = const Duration(milliseconds: 40)}) {
  final words = reply.text.split(RegExp(r'(?<= )'));
  final events = <String>[
    for (var i = 0; i < words.length; i += 3)
      'event: token\ndata: ${jsonEncode({'text': words.sublist(i, i + 3 > words.length ? words.length : i + 3).join()})}\n\n',
    'event: final\ndata: ${jsonEncode({'actions': reply.actions, 'sources': reply.sources, 'mock': true})}\n\n',
  ];
  final stream = Stream<String>.fromIterable(events).asyncMap((e) async {
    await Future<void>.delayed(pause);
    return Uint8List.fromList(utf8.encode(e));
  });
  return ResponseBody(stream, 200, headers: {
    Headers.contentTypeHeader: ['text/event-stream'],
  });
}

Object? mockChat(RequestOptions request) {
  final body = request.data is Map ? (request.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
  return sseFor(mockChatReply(body));
}
