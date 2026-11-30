import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/text_styles.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import 'support_contacts.dart';

/// FAQ and query form. (Was `HelpSupport` in `lib/navigation_screens/help_support.dart`.)
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _query = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _query.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    // The original opened a blank e-mail. The typed details are now included.
    final uri = Uri(
      scheme: 'mailto',
      path: SupportContacts.appEmail,
      query: _encodeQuery({
        'subject': l10n.queryEmailSubject,
        'body': l10n.queryEmailBody(_name.text, _contact.text, _query.text),
      }),
    );
    openLink(context, uri);
  }

  static String _encodeQuery(Map<String, String> params) => params.entries
      .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void back() => context.go(AppRoutes.selectRegion);

    Widget faq(String q, String a) => ExpandableSection(
          title: q,
          titleStyle: AppTextStyles.faqQuestion,
          children: [ListTile(title: Text(a, style: AppTextStyles.body))],
        );

    Widget field(TextEditingController c, String hint) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: TextField(
            controller: c,
            decoration: InputDecoration(border: const OutlineInputBorder(), hintText: hint),
          ),
        );

    return BackTo(
      location: AppRoutes.selectRegion,
      child: Scaffold(
        appBar: EasyFarmAppBar(
          title: l10n.helpSupportTitle,
          leadingWidth: 100,
          leading: IconButton(onPressed: back, icon: const Icon(Icons.arrow_back)),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 15),
              ListTile(
                title: Center(child: Text(l10n.faqTitle, style: const TextStyle(fontSize: 20))),
                subtitle: Text(l10n.faqSubtitle),
              ),
              const SizedBox(height: 15),
              faq(l10n.faq1Question, l10n.faq1Answer),
              faq(l10n.faq2Question, l10n.faq2Answer),
              faq(l10n.faq3Question, l10n.faq3Answer),
              const SizedBox(height: 25),
              ListTile(
                title: Center(child: Text(l10n.cantFindAnswer, style: const TextStyle(fontSize: 18))),
                subtitle: Center(child: Text(l10n.submitQueryBelow)),
              ),
              const SizedBox(height: 10),
              field(_name, l10n.enterYourName),
              field(_contact, l10n.enterYourContact),
              field(_query, l10n.enterYourQuery),
              Center(child: ElevatedButton(onPressed: _submit, child: Text(l10n.submit))),
            ],
          ),
        ),
      ),
    );
  }
}
