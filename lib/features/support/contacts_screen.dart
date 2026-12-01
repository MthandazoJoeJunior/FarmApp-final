import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../farm/farm_providers.dart';
import '../health/health_providers.dart';
import '../health/presentation/health_widgets.dart' show shareHealthScan;
import 'experts.dart';

/// Expert directory (assets/data/experts.json): the farmer's district first,
/// with Call, WhatsApp and Email buttons. Opened from a Health check with
/// [scanId], each card can also share that scan.
class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key, this.district, this.scanId});

  final String? district;
  final String? scanId;

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  String? _type;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final district = widget.district ?? ref.watch(activeFarmProvider).value?.district;
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.contactUsTitle),
      body: AsyncValueView(
        value: ref.watch(expertDirectoryProvider),
        builder: (context, dir) {
          final all = dir.sorted(district: district);
          final types = [for (final t in dir.types) if (all.any((e) => e.type == t.id)) t];
          final list = [for (final e in all) if (_type == null || e.type == _type) e];
          return ListView(
            padding: Spacing.screen,
            children: [
              InfoCard(
                key: const Key('agritexCard'),
                icon: Icons.support_agent_outlined,
                title: district == null ? l10n.talkToExpert : l10n.agritexTitle(district),
                body: district == null ? l10n.agritexNoDistrict : l10n.agritexNoNumbers(district),
              ),
              const SizedBox(height: Spacing.md),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  ChoiceChip(label: Text(l10n.expertsAll), selected: _type == null, onSelected: (_) => setState(() => _type = null)),
                  for (final t in types)
                    ChoiceChip(
                      key: Key('expertType_${t.id}'),
                      label: Text(t.label),
                      selected: _type == t.id,
                      onSelected: (_) => setState(() => _type = t.id),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.md),
              for (final e in list)
                Card(
                  key: Key('expert_${e.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: theme.textTheme.titleMedium),
                        Text([dir.type(e.type)?.label, ?e.office].whereType<String>().join(' · ')),
                        Text(e.district ?? e.province ?? l10n.expertNational, style: theme.textTheme.bodySmall),
                        if (e.hours != null) Text(l10n.expertHours(e.hours!), style: theme.textTheme.bodySmall),
                        if (e.phone != null) Text(e.phone!, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: Spacing.sm),
                        Wrap(
                          spacing: Spacing.sm,
                          runSpacing: Spacing.sm,
                          children: [
                            if (e.phone != null)
                              FilledButton.icon(
                                onPressed: () => openLink(context, telUri(e.phone!)),
                                icon: const Icon(Icons.call_outlined),
                                label: Text(l10n.expertCall),
                              ),
                            if (e.whatsapp != null)
                              OutlinedButton.icon(
                                onPressed: () => openLink(context, whatsAppUri(e.whatsapp!)),
                                icon: const Icon(Icons.chat_outlined),
                                label: Text(l10n.expertWhatsApp),
                              ),
                            if (e.email != null)
                              OutlinedButton.icon(
                                onPressed: () => openLink(context, Uri(scheme: 'mailto', path: e.email)),
                                icon: const Icon(Icons.email_outlined),
                                label: Text(l10n.expertEmail),
                              ),
                            if (widget.scanId != null)
                              OutlinedButton.icon(
                                key: Key('shareTo_${e.id}'),
                                onPressed: () => shareHealthScan(ref, l10n, widget.scanId!),
                                icon: const Icon(Icons.share_outlined),
                                label: Text(l10n.shareScan),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
