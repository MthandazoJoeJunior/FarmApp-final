import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../data/providers.dart';
import '../../crop_guides/crop_guide_screen.dart' show DiseaseCard;
import '../../farm/farm_providers.dart';
import '../domain/symptom_checker.dart';
import '../health_providers.dart';

/// Offline symptom checker built from crops.json: pick signs, see matching problems.
class SymptomCheckerScreen extends ConsumerStatefulWidget {
  const SymptomCheckerScreen({super.key, this.cropId});

  final String? cropId;

  @override
  ConsumerState<SymptomCheckerScreen> createState() => _SymptomCheckerScreenState();
}

class _SymptomCheckerScreenState extends ConsumerState<SymptomCheckerScreen> {
  late String _crop = widget.cropId ?? 'maize';
  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final district = ref.watch(activeFarmProvider).value?.district;
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.symptomTitle),
      body: AsyncValueView(
        value: combineAsync(ref.watch(cropCatalogProvider), ref.watch(symptomCatalogProvider)),
        builder: (context, data) {
          final (crops, catalog) = data;
          final crop = crops.byId(_crop) ?? crops.crops.first;
          final symptoms = catalog.forCrop(crop);
          final matches = matchSymptoms(crop, _picked);
          return ListView(
            padding: Spacing.screen,
            children: [
              Text(l10n.symptomIntro, style: theme.textTheme.bodyLarge),
              const SizedBox(height: Spacing.lg),
              DropdownButtonFormField<String>(
                key: const Key('symptomCrop'),
                initialValue: crop.id,
                decoration: InputDecoration(labelText: l10n.fieldCrop),
                items: [for (final c in crops.crops) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() {
                  _crop = v!;
                  _picked.clear();
                }),
              ),
              const SizedBox(height: Spacing.md),
              // One collapsible group per plant part keeps the list short; long labels wrap.
              for (final (i, MapEntry(key: group, value: label)) in catalog.groups.entries.indexed)
                if (symptoms.where((s) => s.group == group).toList() case final list when list.isNotEmpty)
                  Card(
                    child: ExpansionTile(
                      key: PageStorageKey('group_${crop.id}_$group'),
                      initiallyExpanded: i == 0,
                      title: Text(label, style: theme.textTheme.titleMedium),
                      subtitle: Text(l10n.symptomPicked(list.where((s) => _picked.contains(s.id)).length)),
                      children: [
                        for (final s in list)
                          CheckboxListTile(
                            key: Key('symptom_${s.id}'),
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _picked.contains(s.id),
                            title: Text(s.label),
                            onChanged: (on) => setState(() => on! ? _picked.add(s.id) : _picked.remove(s.id)),
                          ),
                      ],
                    ),
                  ),
              SectionHeader(title: l10n.symptomResults),
              if (_picked.isEmpty) Text(l10n.symptomNone),
              for (final m in matches.take(5))
                Card(
                  child: ExpansionTile(
                    key: Key('match_${m.disease.id}'),
                    title: Text(m.disease.name),
                    subtitle: Text(l10n.symptomMatches(m.matched)),
                    children: [DiseaseCard(disease: m.disease)],
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              DisclaimerBanner(
                message: l10n.healthDisclaimer,
                onTalkToExpert: () => context.go(AppRoutes.contactsFor(district)),
              ),
            ],
          );
        },
      ),
    );
  }
}
