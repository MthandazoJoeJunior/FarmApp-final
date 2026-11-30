import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../calculators/farm_calculators.dart';

double? _parse(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

String _fmt(BuildContext context, num value, {int decimals = 0}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final f = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals);
  return f.format(value);
}

/// Collapsible card holding one calculator, so tabs stay short.
class _CalcCard extends StatelessWidget {
  const _CalcCard({required this.title, required this.fields, required this.result, this.note});

  final String title;
  final List<Widget> fields;
  final String result;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.calculate_outlined, color: theme.colorScheme.primary),
        title: Text(title, style: theme.textTheme.titleMedium),
        shape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note != null) Text(note!, style: theme.textTheme.bodySmall),
          for (final f in fields) Padding(padding: const EdgeInsets.only(top: Spacing.md), child: f),
          const SizedBox(height: Spacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Spacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              result,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
        ],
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
      decoration: InputDecoration(labelText: label),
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

class PopulationCalculator extends StatefulWidget {
  const PopulationCalculator({super.key});

  @override
  State<PopulationCalculator> createState() => PopulationCalculatorState();
}

class PopulationCalculatorState extends _CalcState<PopulationCalculator> {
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

class FertilizerCalculator extends StatefulWidget {
  const FertilizerCalculator({super.key});

  @override
  State<FertilizerCalculator> createState() => FertilizerCalculatorState();
}

class FertilizerCalculatorState extends _CalcState<FertilizerCalculator> {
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

class KnapsackCalculator extends StatefulWidget {
  const KnapsackCalculator({super.key});

  @override
  State<KnapsackCalculator> createState() => KnapsackCalculatorState();
}

class KnapsackCalculatorState extends _CalcState<KnapsackCalculator> {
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

class MaizeYieldCalculator extends StatefulWidget {
  const MaizeYieldCalculator({super.key});

  @override
  State<MaizeYieldCalculator> createState() => MaizeYieldCalculatorState();
}

class MaizeYieldCalculatorState extends _CalcState<MaizeYieldCalculator> {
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
