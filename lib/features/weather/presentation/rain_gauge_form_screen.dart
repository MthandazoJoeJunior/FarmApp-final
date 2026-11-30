import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/navigation_guards.dart';
import '../../farm/farm_providers.dart';
import '../domain/weather_models.dart';
import '../weather_providers.dart';

/// Add one rain gauge reading (date + mm).
class RainGaugeFormScreen extends ConsumerStatefulWidget {
  const RainGaugeFormScreen({super.key});

  @override
  ConsumerState<RainGaugeFormScreen> createState() => _RainGaugeFormScreenState();
}

class _RainGaugeFormScreenState extends ConsumerState<RainGaugeFormScreen> {
  late DateTime _date = dateOnly(ref.read(clockProvider)());
  final _mm = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _mm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _mm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final value = double.tryParse(_mm.text.trim().replaceAll(',', '.'));
    if (value == null || value < 0 || value > 500) {
      setState(() => _error = l10n.rainGaugeInvalid);
      return;
    }
    await ref.read(rainGaugeProvider.notifier).put(RainGaugeReading(date: _date, mm: value));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = dateOnly(ref.read(clockProvider)());
    return DiscardChangesGuard(
      isDirty: _mm.text.trim().isNotEmpty,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.rainGaugeAdd),
        body: ListView(
          padding: Spacing.screen,
          children: [
            Text(l10n.rainGaugeBody, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.lg),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(l10n.rainGaugeDate),
              subtitle: Text(DateFormat('EEEE d MMMM y').format(_date)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: today.subtract(const Duration(days: 60)),
                  lastDate: today,
                );
                if (picked != null) setState(() => _date = dateOnly(picked));
              },
            ),
            const SizedBox(height: Spacing.md),
            TextField(
              key: const Key('rainGaugeMm'),
              controller: _mm,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.rainGaugeMm, errorText: _error, suffixText: 'mm'),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton(onPressed: _save, child: Text(l10n.rainGaugeSave)),
          ],
        ),
      ),
    );
  }
}
