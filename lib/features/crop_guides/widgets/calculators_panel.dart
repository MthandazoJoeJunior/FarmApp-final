import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/text_styles.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../calculators/farm_calculators.dart';

/// "Farm calculators" section shown at the bottom of every crop guide.
class CalculatorsPanel extends StatelessWidget {
  const CalculatorsPanel({super.key, this.showMaizeYield = false});

  final bool showMaizeYield;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ExpandableSection(
      title: l10n.calculatorsTitle,
      children: [
        const _PopulationCalculator(),
        const _FertilizerCalculator(),
        const _KnapsackCalculator(),
        if (showMaizeYield) const _MaizeYieldCalculator(),
        const SizedBox(height: 12),
      ],
    );
  }
}

double? _parse(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

String _fmt(BuildContext context, num value, {int decimals = 0}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final f = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals);
  return f.format(value);
}

class _CalcCard extends StatelessWidget {
  const _CalcCard({required this.title, required this.fields, required this.result, this.note});

  final String title;
  final List<Widget> fields;
  final String result;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.tileTitle),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(note!, style: AppTextStyles.caption),
            ],
            for (final f in fields) Padding(padding: const EdgeInsets.only(top: 12), child: f),
            const SizedBox(height: 12),
            Text(result, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label, required this.onChanged});

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      onChanged: (_) => onChanged(),
    );
  }
}

/// Base for calculators that own a few text fields.
abstract class _CalcState<T extends StatefulWidget> extends State<T> {
  List<TextEditingController> get controllers;

  void refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }
}

class _PopulationCalculator extends StatefulWidget {
  const _PopulationCalculator();

  @override
  State<_PopulationCalculator> createState() => _PopulationCalculatorState();
}

class _PopulationCalculatorState extends _CalcState<_PopulationCalculator> {
  final _row = TextEditingController();
  final _station = TextEditingController();
  final _plants = TextEditingController(text: '1');

  @override
  List<TextEditingController> get controllers => [_row, _station, _plants];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final row = _parse(_row), station = _parse(_station), plants = _parse(_plants);
    var result = l10n.calcEnterNumbers;
    if (row != null && station != null && plants != null && row > 0 && station > 0 && plants >= 1) {
      final p = plantPopulationPerHa(
        rowSpacingM: row / 100,
        stationSpacingM: station / 100,
        plantsPerStation: plants.round(),
      );
      result = l10n.calcPopulationResult(_fmt(context, p));
    }
    return _CalcCard(
      title: l10n.calcPopulationTitle,
      result: result,
      fields: [
        _NumberField(controller: _row, label: l10n.calcRowSpacingCm, onChanged: refresh),
        _NumberField(controller: _station, label: l10n.calcStationSpacingCm, onChanged: refresh),
        _NumberField(controller: _plants, label: l10n.calcPlantsPerStation, onChanged: refresh),
      ],
    );
  }
}

class _FertilizerCalculator extends StatefulWidget {
  const _FertilizerCalculator();

  @override
  State<_FertilizerCalculator> createState() => _FertilizerCalculatorState();
}

class _FertilizerCalculatorState extends _CalcState<_FertilizerCalculator> {
  final _kgHa = TextEditingController();

  @override
  List<TextEditingController> get controllers => [_kgHa];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kg = _parse(_kgHa);
    final result = kg == null || kg < 0
        ? l10n.calcEnterNumbers
        : l10n.calcFertilizerResult(
            _fmt(context, kgPerHaToBagsPerHa(kg), decimals: 1),
            _fmt(context, kgPerHaToKgPerAcre(kg), decimals: 1),
          );
    return _CalcCard(
      title: l10n.calcFertilizerTitle,
      result: result,
      fields: [_NumberField(controller: _kgHa, label: l10n.calcKgPerHa, onChanged: refresh)],
    );
  }
}

class _KnapsackCalculator extends StatefulWidget {
  const _KnapsackCalculator();

  @override
  State<_KnapsackCalculator> createState() => _KnapsackCalculatorState();
}

class _KnapsackCalculatorState extends _CalcState<_KnapsackCalculator> {
  final _volume = TextEditingController();
  final _tank = TextEditingController();
  final _label = TextEditingController();

  @override
  List<TextEditingController> get controllers => [_volume, _tank, _label];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final volume = _parse(_volume), tank = _parse(_tank), label = _parse(_label);
    var result = l10n.calcEnterNumbers;
    if (volume != null && tank != null && label != null && volume > 0 && tank > 0 && label > 0) {
      final tanks = knapsacksPerHa(sprayVolumeLPerHa: volume, tankSizeL: tank);
      final product = productPerTank(labelRatePerHa: label, knapsacksPerHa: tanks);
      result = l10n.calcKnapsackResult(
        _fmt(context, tanks, decimals: 1),
        _fmt(context, product, decimals: 1),
      );
    }
    return _CalcCard(
      title: l10n.calcKnapsackTitle,
      note: l10n.calcLabelRateNote,
      result: result,
      fields: [
        _NumberField(controller: _volume, label: l10n.calcSprayVolume, onChanged: refresh),
        _NumberField(controller: _tank, label: l10n.calcTankSize, onChanged: refresh),
        _NumberField(controller: _label, label: l10n.calcLabelRate, onChanged: refresh),
      ],
    );
  }
}

class _MaizeYieldCalculator extends StatefulWidget {
  const _MaizeYieldCalculator();

  @override
  State<_MaizeYieldCalculator> createState() => _MaizeYieldCalculatorState();
}

class _MaizeYieldCalculatorState extends _CalcState<_MaizeYieldCalculator> {
  final _samples = List.generate(4, (_) => TextEditingController());
  final _moisture = TextEditingController();

  @override
  List<TextEditingController> get controllers => [..._samples, _moisture];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final samples = [
      for (final c in _samples)
        if (_parse(c) case final v? when v >= 0) v,
    ];
    final moisture = _parse(_moisture);
    var result = l10n.calcEnterNumbers;
    if (samples.isNotEmpty && moisture != null && moisture >= 0 && moisture < 100) {
      final kgHa = averageMaizeYieldKgPerHa(grainKgSamples: samples, moisturePercent: moisture);
      result = l10n.calcYieldResult(_fmt(context, kgHa / 1000, decimals: 1));
    }
    return _CalcCard(
      title: l10n.calcYieldTitle,
      note: l10n.calcYieldHelp,
      result: result,
      fields: [
        for (var i = 0; i < _samples.length; i++)
          _NumberField(controller: _samples[i], label: l10n.calcYieldSample(i + 1), onChanged: refresh),
        _NumberField(controller: _moisture, label: l10n.calcMoisture, onChanged: refresh),
      ],
    );
  }
}
