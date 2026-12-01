import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/providers.dart';
import '../growth/presentation/growth_widgets.dart' show sourceList;
import 'faq.dart';
import 'support_contacts.dart';
import 'support_providers.dart';

/// FAQ (assets/data/faq.json), useful links (assets/data/links.json) and a
/// question form. Leaving with typed text asks "Discard your answers?".
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _query = TextEditingController();

  bool get _dirty => [_name, _contact, _query].any((c) => c.text.trim().isNotEmpty);

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _contact, _query]) {
      c.addListener(_onChanged);
    }
  }

  bool _wasDirty = false;
  void _onChanged() {
    if (_dirty != _wasDirty) setState(() => _wasDirty = _dirty);
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _query.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    final uri = Uri(
      scheme: 'mailto',
      path: SupportContacts.appEmail,
      query: {
        'subject': l10n.queryEmailSubject,
        'body': l10n.queryEmailBody(_name.text, _contact.text, _query.text),
      }.entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&'),
    );
    openLink(context, uri);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final catalog = ref.watch(cropCatalogProvider).value;
    final faqs = ref.watch(faqProvider).value?.entries ?? const <FaqEntry>[];
    final links = ref.watch(usefulLinksProvider).value?.companies ?? const <CompanyLinks>[];

    Widget faq(FaqEntry e) => Card(
          key: Key('faq_${e.id}'),
          child: ExpansionTile(
            title: Text(e.question, style: theme.textTheme.titleSmall),
            shape: const Border(),
            childrenPadding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
            expandedAlignment: Alignment.centerLeft,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.answer, style: theme.textTheme.bodyMedium),
              if (e.source != null && catalog != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(l10n.causeSources(sourceList(catalog, [e.source!])), style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        );

    Widget company(CompanyLinks c) => Card(
          key: Key('links_${c.id}'),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: theme.textTheme.titleSmall),
                if (c.note != null) Text(c.note!, style: theme.textTheme.bodySmall),
                const SizedBox(height: Spacing.sm),
                Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: [
                  for (final (url, label, icon) in [
                    (c.buyOnline, l10n.linkBuyOnline, Icons.shopping_cart_outlined),
                    (c.videos, l10n.linkVideos, Icons.play_circle_outline),
                    (c.contact, l10n.linkContactAgronomist, Icons.support_agent_outlined),
                  ])
                    if (url != null)
                      OutlinedButton.icon(
                        onPressed: () => openLink(context, Uri.parse(url)),
                        icon: Icon(icon),
                        label: Text(label),
                      ),
                ]),
              ],
            ),
          ),
        );

    Widget field(TextEditingController c, String label, {int lines = 1}) => Padding(
          padding: const EdgeInsets.only(bottom: Spacing.md),
          child: TextField(
            controller: c,
            minLines: lines,
            maxLines: lines,
            decoration: InputDecoration(labelText: label),
          ),
        );

    return DiscardChangesGuard(
      isDirty: _dirty,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.helpSupportTitle),
        body: ListView(
          padding: Spacing.screen,
          children: [
            Text(l10n.faqTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: Spacing.xs),
            Text(l10n.faqSubtitle, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            for (final e in faqs) ...[faq(e), const SizedBox(height: Spacing.sm)],
            SectionHeader(title: l10n.usefulLinksTitle),
            Text(l10n.linksNeutralNote, style: theme.textTheme.bodySmall),
            const SizedBox(height: Spacing.sm),
            for (final c in links) company(c),
            SectionHeader(title: l10n.cantFindAnswer),
            Text(l10n.submitQueryBelow, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Spacing.md),
            field(_name, l10n.enterYourName),
            field(_contact, l10n.enterYourContact),
            field(_query, l10n.enterYourQuery, lines: 4),
            FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.send_outlined), label: Text(l10n.submit)),
            const SizedBox(height: Spacing.xl),
          ],
        ),
      ),
    );
  }
}
