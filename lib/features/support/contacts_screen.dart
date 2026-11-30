import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import 'support_contacts.dart';

/// Call and e-mail buttons. (Was `Contacts` in `lib/navigation_screens/contacts.dart`.)
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void back() => context.go(AppRoutes.selectRegion);

    Widget contact(IconData icon, String title, String subtitle, Uri uri) => ListTile(
          leading: Icon(icon),
          title: Text(title, style: AppTextStyles.tileTitle),
          subtitle: Text(subtitle),
          onTap: () => openLink(context, uri),
        );

    return BackTo(
      location: AppRoutes.selectRegion,
      child: Scaffold(
        appBar: EasyFarmAppBar(
          title: l10n.contactUsTitle,
          leadingWidth: 100,
          leading: IconButton(onPressed: back, icon: const Icon(Icons.arrow_back)),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 40),
              const CircleAvatar(
                radius: 110,
                backgroundImage: AssetImage('assets/images/helpdesk.png'),
                backgroundColor: AppColors.avatarBackground,
                foregroundColor: Colors.white,
              ),
              contact(Icons.call, l10n.callUs, SupportContacts.appPhone, telUri(SupportContacts.appPhone)),
              contact(Icons.email, l10n.emailUs, SupportContacts.appEmail,
                  Uri(scheme: 'mailto', path: SupportContacts.appEmail)),
              const SizedBox(height: 25),
              contact(Icons.call, l10n.callSeedCo, SupportContacts.seedCoPhone, telUri(SupportContacts.seedCoPhone)),
              contact(Icons.call, l10n.callFarmAndCity, SupportContacts.farmAndCityPhone,
                  telUri(SupportContacts.farmAndCityPhone)),
              contact(Icons.call, l10n.callAma, '+263 242 308662', telUri(SupportContacts.amaPhone)),
            ],
          ),
        ),
      ),
    );
  }
}
