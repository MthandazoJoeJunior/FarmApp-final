import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../farm/farm_providers.dart';
import '../domain/growth_context.dart';
import '../domain/growth_models.dart';
import '../domain/growth_rules.dart';
import '../growth_providers.dart';
import 'growth_widgets.dart';

enum _LeaveChoice { save, discard, stay }

/// "Why is it behind?": one question per screen, big buttons, skip allowed.
/// Back goes to the previous question; leaving asks to save or discard.
class SurveyScreen extends ConsumerStatefulWidget {
  const SurveyScreen({super.key, required this.scanId});

  final String scanId;

  @override
  ConsumerState<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends ConsumerState<SurveyScreen> {
  SurveyAnswers? _answers;
  var _step = 0;
  var _dirty = false;
  final _numbers = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final c in _numbers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _init(GrowthScan scan, int total) {
    if (_answers != null) return;
    _answers = {...scan.answers};
    _step = scan.surveyStep.clamp(0, total - 1);
  }

  TextEditingController _number(String id) => _numbers.putIfAbsent(id, () {
        final v = _answers![id];
        return TextEditingController(text: v is num ? cm(v.toDouble()) : '');
      });

  void _set(String id, Object? value) => setState(() {
        if (value == null) {
          _answers!.remove(id);
        } else {
          _answers![id] = value;
        }
        _dirty = true;
      });

  Future<void> _saveProgress(GrowthScan scan) =>
      ref.read(growthProvider.notifier).saveScan(scan.copyWith(answers: {..._answers!}, surveyStep: _step));

  Future<void> _finish(GrowthDeps deps, GrowthScan scan) async {
    final regionId = ref.read(appSettingsProvider).regionId;
    final known = ref.read(growthKnownProvider(scan.plantingId));
    final answers = {..._answers!};
    final causes = deps.rules.diagnose(
      factsForScan(deps: deps, scan: scan, answers: answers, known: known, regionId: regionId),
    );
    await ref.read(growthProvider.notifier).saveScan(scan.copyWith(
          answers: answers,
          surveyStep: 0,
          surveyDone: true,
          causes: [for (final c in causes) c.rule.id],
        ));
    if (!mounted) return;
    _dirty = false;
    context.pushReplacement(AppRoutes.causes(scan.id));
  }

  Future<void> _onBack(GrowthScan scan) async {
    if (_step > 0) {
      setState(() => _step--);
      return;
    }
    final navigator = Navigator.of(context);
    if (!_dirty) {
      navigator.pop();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.leaveSurveyTitle),
        content: Text(l10n.leaveSurveyBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(_LeaveChoice.stay), child: Text(l10n.keepGoing)),
          TextButton(onPressed: () => Navigator.of(context).pop(_LeaveChoice.discard), child: Text(l10n.discard)),
          FilledButton(onPressed: () => Navigator.of(context).pop(_LeaveChoice.save), child: Text(l10n.saveAndLeave)),
        ],
      ),
    );
    switch (choice) {
      case _LeaveChoice.save:
        await _saveProgress(scan);
        navigator.pop();
      case _LeaveChoice.discard:
        navigator.pop();
      case _LeaveChoice.stay || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deps = ref.watch(growthDepsProvider);
    final scan = deps.value?.growth.scan(widget.scanId);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && scan != null) _onBack(scan);
        if (!didPop && scan == null) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.surveyTitle),
        body: AsyncValueView(
          value: deps,
          builder: (context, d) {
            final planting = scan == null ? null : d.growth.planting(scan.plantingId);
            if (scan == null || planting == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
            final questions = d.rules.surveyFor(planting.cropId);
            _init(scan, questions.length);
            final q = questions[_step];
            final last = _step == questions.length - 1;
            void next() => last ? _finish(d, scan) : setState(() => _step++);
            return Column(
              children: [
                LinearProgressIndicator(value: (_step + 1) / questions.length),
                Expanded(
                  child: ListView(
                    padding: Spacing.screen,
                    children: [
                      Text(l10n.surveyProgress(_step + 1, questions.length),
                          key: const Key('surveyProgress'), style: Theme.of(context).textTheme.labelLarge),
                      if (_step == 0) ...[
                        const SizedBox(height: Spacing.md),
                        _KnownCard(deps: d, planting: planting),
                      ],
                      const SizedBox(height: Spacing.md),
                      Semantics(
                        header: true,
                        child: Text(q.title, key: Key('question_${q.id}'), style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      if (q.help != null) ...[
                        const SizedBox(height: Spacing.sm),
                        Text(q.help!, style: Theme.of(context).textTheme.bodyLarge),
                      ],
                      for (final f in q.fields) _field(context, f, planting.cropId),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.lg, Spacing.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('skipQuestion'),
                            onPressed: next,
                            child: Text(l10n.skipQuestion),
                          ),
                        ),
                        const SizedBox(width: Spacing.md),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            key: const Key('nextQuestion'),
                            onPressed: next,
                            child: Text(last ? l10n.seeCauses : l10n.nextQuestion),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _field(BuildContext context, SurveyField f, String cropId) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final label = f.label == null
        ? const SizedBox(height: Spacing.md)
        : Padding(
            padding: const EdgeInsets.only(top: Spacing.lg, bottom: Spacing.sm),
            child: Text(f.label!, style: theme.textTheme.titleMedium),
          );
    switch (f.type) {
      case SurveyFieldType.number:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label,
            TextField(
              key: Key('answer_${f.id}'),
              controller: _number(f.id),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: theme.textTheme.titleLarge,
              decoration: InputDecoration(hintText: l10n.numberHint, suffixText: f.unit),
              onChanged: (s) => _set(f.id, num.tryParse(s.trim().replaceAll(',', '.'))),
            ),
          ],
        );
      case SurveyFieldType.single || SurveyFieldType.multi:
        final multi = f.type == SurveyFieldType.multi;
        final current = _answers![f.id];
        bool selected(String id) => multi ? (current is List && current.contains(id)) : current == id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label,
            for (final o in f.optionsFor(cropId))
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: _OptionButton(
                  key: Key('option_${f.id}_${o.id}'),
                  label: o.label,
                  selected: selected(o.id),
                  multi: multi,
                  onTap: () {
                    if (!multi) {
                      _set(f.id, selected(o.id) ? null : o.id);
                      return;
                    }
                    final list = [...(current is List ? current.cast<String>() : const <String>[])];
                    // "None" options clear the others, and the other way round.
                    const exclusive = {'none', 'normal'};
                    if (list.contains(o.id)) {
                      list.remove(o.id);
                    } else if (exclusive.contains(o.id)) {
                      list
                        ..clear()
                        ..add(o.id);
                    } else {
                      list
                        ..removeWhere(exclusive.contains)
                        ..add(o.id);
                    }
                    _set(f.id, list.isEmpty ? null : list);
                  },
                ),
              ),
          ],
        );
    }
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({super.key, required this.label, required this.selected, required this.multi, required this.onTap});

  final String label;
  final bool selected;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = multi
        ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
        : (selected ? Icons.radio_button_checked : Icons.radio_button_unchecked);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              child: Row(
                children: [
                  Icon(icon, color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pre-filled facts: variety, planting date, rain, dry spell.
class _KnownCard extends ConsumerWidget {
  const _KnownCard({required this.deps, required this.planting});

  final GrowthDeps deps;
  final Planting planting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final known = ref.watch(growthKnownProvider(planting.id));
    final today = ref.watch(clockProvider)();
    final variety = deps.varietyName(planting);
    final rain = known.rain;
    final lines = [
      if (variety != null) l10n.knownVariety(variety),
      l10n.knownPlanted(longDate.format(planting.plantingDate), daysSincePlanting(planting, today)),
      if (rain != null && rain.gaugeDays > 0) l10n.knownRainGauge(cm(rain.gaugeMm), rain.gaugeDays),
      if (rain != null && rain.modelDays > 0) l10n.knownRainModel(cm(rain.modelMm), rain.modelDays),
      if (known.drySpell == null)
        l10n.knownNoWeather
      else if (known.drySpellAhead)
        l10n.knownDrySpellAhead
      else if (known.drySpell!)
        l10n.knownDrySpell(known.recentDryDays!)
      else
        l10n.knownNoDrySpell,
    ];
    return InfoCard(
      key: const Key('knownCard'),
      icon: Icons.fact_check_outlined,
      title: l10n.knownTitle,
      body: lines.join('\n'),
    );
  }
}
