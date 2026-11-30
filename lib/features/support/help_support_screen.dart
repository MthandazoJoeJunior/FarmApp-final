import 'package:flutter/material.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import 'support_contacts.dart';

/// FAQ and a question form. Leaving with typed text asks "Discard your answers?".
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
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

    Widget faq(String q, String a) => Card(
          child: ExpansionTile(
            title: Text(q, style: theme.textTheme.titleSmall),
            shape: const Border(),
            childrenPadding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
            expandedAlignment: Alignment.centerLeft,
            children: [Text(a, style: theme.textTheme.bodyMedium)],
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
            faq(l10n.faq1Question, l10n.faq1Answer),
            const SizedBox(height: Spacing.sm),
            faq(l10n.faq2Question, l10n.faq2Answer),
            const SizedBox(height: Spacing.sm),
            faq(l10n.faq3Question, l10n.faq3Answer),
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
