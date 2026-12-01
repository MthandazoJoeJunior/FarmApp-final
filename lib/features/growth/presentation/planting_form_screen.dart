import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/navigation_guards.dart';
import '../../farm/farm_providers.dart';
import '../domain/growth_models.dart';
import '../growth_providers.dart';
import 'growth_widgets.dart';

const _otherVariety = '__other__';

/// Add or edit a planting: crop, variety, field, dates, area, irrigation.
class PlantingFormScreen extends ConsumerStatefulWidget {
  const PlantingFormScreen({super.key, this.plantingId});

  /// Null for a new planting.
  final String? plantingId;

  @override
  ConsumerState<PlantingFormScreen> createState() => _PlantingFormScreenState();
}

class _PlantingFormScreenState extends ConsumerState<PlantingFormScreen> {
  final _form = GlobalKey<FormState>();
  final _field = TextEditingController();
  final _otherName = TextEditingController();
  final _area = TextEditingController();
  String? _crop;
  String? _variety;
  DateTime? _planted;
  DateTime? _emerged;
  bool _irrigated = false;
  bool _dirty = false;
  bool _loaded = false;
  bool _showDateErrors = false;

  @override
  void dispose() {
    _field.dispose();
    _otherName.dispose();
    _area.dispose();
    super.dispose();
  }

  void _load(GrowthDeps deps) {
    if (_loaded) return;
    _loaded = true;
    final p = widget.plantingId == null ? null : deps.growth.planting(widget.plantingId!);
    if (p == null) {
      _irrigated = ref.read(activeFarmProvider).value?.irrigated ?? false;
      return;
    }
    _crop = p.cropId;
    _variety = p.varietyId ?? (p.varietyOther == null ? null : _otherVariety);
    _otherName.text = p.varietyOther ?? '';
    _field.text = p.fieldName;
    _planted = p.plantingDate;
    _emerged = p.emergenceDate;
    _area.text = p.areaHa == null ? '' : cm(p.areaHa!);
    _irrigated = p.irrigated;
  }

  void _changed(VoidCallback f) => setState(() {
        f();
        _dirty = true;
      });

  String? _plantedError(AppLocalizations l10n, DateTime today) {
    if (_planted == null) return _showDateErrors ? l10n.requiredField : null;
    if (_planted!.isAfter(today)) return l10n.dateInFuture;
    return null;
  }

  String? _emergedError(AppLocalizations l10n, DateTime today) {
    if (_emerged == null) return null;
    if (_planted != null && _emerged!.isBefore(_planted!)) return l10n.emergenceBeforePlanting;
    if (_emerged!.isAfter(today)) return l10n.dateInFuture;
    return null;
  }

  Future<void> _pickDate({required bool emergence}) async {
    final today = ref.read(clockProvider)();
    final initial = (emergence ? _emerged ?? _planted : _planted) ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: DateTime(today.year - 1),
      lastDate: today,
    );
    if (picked == null) return;
    _changed(() => emergence ? _emerged = picked : _planted = picked);
  }

  Future<void> _save(GrowthDeps deps) async {
    final l10n = AppLocalizations.of(context);
    final today = ref.read(clockProvider)();
    setState(() => _showDateErrors = true);
    final ok = _form.currentState!.validate();
    if (!ok || _plantedError(l10n, today) != null || _emergedError(l10n, today) != null) return;
    final other = _variety == _otherVariety ? _otherName.text.trim() : null;
    final planting = Planting(
      id: widget.plantingId ?? newGrowthId('planting', today),
      cropId: _crop!,
      varietyId: _variety == null || _variety == _otherVariety ? null : _variety,
      varietyOther: other == null || other.isEmpty ? null : other,
      fieldName: _field.text.trim(),
      plantingDate: _planted!,
      emergenceDate: _emerged,
      areaHa: double.tryParse(_area.text.trim().replaceAll(',', '.')),
      irrigated: _irrigated,
    );
    await ref.read(growthProvider.notifier).savePlanting(planting);
    if (!mounted) return;
    setState(() => _dirty = false);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(clockProvider)();
    return DiscardChangesGuard(
      isDirty: _dirty,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: widget.plantingId == null ? l10n.plantingFormNew : l10n.plantingFormEdit),
        body: AsyncValueView(
          value: ref.watch(growthDepsProvider),
          builder: (context, deps) {
            _load(deps);
            final varieties = _crop == null
                ? const []
                : [for (final v in deps.seeds?.forCrop(_crop!) ?? const []) if (v.active) v];
            final plantedError = _plantedError(l10n, today);
            final emergedError = _emergedError(l10n, today);
            return Form(
              key: _form,
              child: ListView(
                padding: Spacing.screen,
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('cropField'),
                    initialValue: _crop,
                    decoration: InputDecoration(labelText: l10n.fieldCrop),
                    items: [
                      for (final c in deps.crops.crops) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    validator: (v) => v == null ? l10n.requiredField : null,
                    onChanged: (v) => _changed(() {
                      _crop = v;
                      _variety = null;
                    }),
                  ),
                  const SizedBox(height: Spacing.lg),
                  DropdownButtonFormField<String>(
                    key: ValueKey('varietyField_$_crop'),
                    initialValue: _variety,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.fieldVariety),
                    items: [
                      for (final v in varieties) DropdownMenuItem(value: v.id, child: Text(v.name)),
                      DropdownMenuItem(value: _otherVariety, child: Text(l10n.varietyOther)),
                    ],
                    onChanged: _crop == null ? null : (v) => _changed(() => _variety = v),
                  ),
                  if (_variety == _otherVariety) ...[
                    const SizedBox(height: Spacing.lg),
                    TextFormField(
                      controller: _otherName,
                      decoration: InputDecoration(labelText: l10n.fieldVarietyOther),
                      onChanged: (_) => _changed(() {}),
                    ),
                  ],
                  const SizedBox(height: Spacing.lg),
                  TextFormField(
                    key: const Key('fieldNameField'),
                    controller: _field,
                    decoration: InputDecoration(labelText: l10n.fieldFieldName, hintText: l10n.fieldFieldNameHint),
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => (v ?? '').trim().isEmpty ? l10n.requiredField : null,
                    onChanged: (_) => _changed(() {}),
                  ),
                  const SizedBox(height: Spacing.md),
                  _DateTile(
                    key: const Key('plantingDateField'),
                    label: l10n.fieldPlantingDate,
                    value: _planted,
                    error: plantedError,
                    onTap: () => _pickDate(emergence: false),
                  ),
                  _DateTile(
                    key: const Key('emergenceDateField'),
                    label: l10n.fieldEmergenceDate,
                    value: _emerged,
                    hint: l10n.emergenceHint,
                    error: emergedError,
                    onTap: () => _pickDate(emergence: true),
                    onClear: _emerged == null ? null : () => _changed(() => _emerged = null),
                  ),
                  const SizedBox(height: Spacing.md),
                  TextFormField(
                    controller: _area,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: l10n.fieldAreaHa),
                    onChanged: (_) => _changed(() {}),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.fieldIrrigated),
                    subtitle: Text(l10n.fieldIrrigatedSub),
                    value: _irrigated,
                    onChanged: (v) => _changed(() => _irrigated = v),
                  ),
                  const SizedBox(height: Spacing.lg),
                  FilledButton(
                    key: const Key('savePlanting'),
                    onPressed: () => _save(deps),
                    child: Text(l10n.save),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({super.key, required this.label, required this.value, required this.onTap, this.hint, this.error, this.onClear});

  final String label;
  final DateTime? value;
  final String? hint;
  final String? error;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_outlined),
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value == null ? l10n.pickDate : longDate.format(value!),
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
          if (hint != null) Text(hint!),
          if (error != null) Text(error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
      trailing: onClear == null ? null : IconButton(icon: const Icon(Icons.clear), tooltip: l10n.cancel, onPressed: onClear),
      onTap: onTap,
    );
  }
}
