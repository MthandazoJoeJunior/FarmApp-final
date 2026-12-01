import 'package:flutter/material.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import 'support_contacts.dart';

/// Call and e-mail buttons. Opened from a Growth check with the farm's
/// [district], it starts with a note about the local AGRITEX office.
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key, this.district});

  final String? district;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget contact(IconData icon, String title, String subtitle, Uri uri) => Card(
          child: ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openLink(context, uri),
          ),
        );

    final items = [
      InfoCard(
        key: const Key('agritexCard'),
        icon: Icons.support_agent_outlined,
        title: district == null ? l10n.talkToExpert : l10n.agritexTitle(district!),
        body: district == null ? l10n.agritexNoDistrict : l10n.agritexNoNumbers(district!),
      ),
      contact(Icons.call_outlined, l10n.callUs, SupportContacts.appPhone, telUri(SupportContacts.appPhone)),
      contact(Icons.email_outlined, l10n.emailUs, SupportContacts.appEmail,
          Uri(scheme: 'mailto', path: SupportContacts.appEmail)),
      contact(Icons.call_outlined, l10n.callSeedCo, SupportContacts.seedCoPhone, telUri(SupportContacts.seedCoPhone)),
      contact(Icons.call_outlined, l10n.callFarmAndCity, SupportContacts.farmAndCityPhone,
          telUri(SupportContacts.farmAndCityPhone)),
      contact(Icons.call_outlined, l10n.callAma, SupportContacts.amaPhone, telUri(SupportContacts.amaPhone)),
    ];

    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.contactUsTitle),
      body: ListView.separated(
        padding: Spacing.screen,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: Spacing.sm),
        itemBuilder: (_, i) => items[i],
      ),
    );
  }
}
