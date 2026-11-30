import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/providers.dart';

/// More tab: region, contacts, help, about, settings.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
    final region = ref.watch(regionCatalogProvider).value?.byId(regionId ?? '');

    Widget item(IconData icon, String title, String location, {String? subtitle}) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(location),
        );

    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.moreTitle),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          children: [
            item(Icons.place_outlined, l10n.moreMyRegion, AppRoutes.regionPicker,
                subtitle: region == null ? l10n.moreNoRegion : l10n.regionOption(region.code)),
            item(Icons.agriculture_outlined, l10n.moreMyFarm, AppRoutes.farm),
            const Divider(),
            item(Icons.call_outlined, l10n.contactUsTitle, AppRoutes.contacts),
            item(Icons.help_outline, l10n.helpSupportTitle, AppRoutes.help),
            item(Icons.info_outline, l10n.aboutTitle, AppRoutes.about),
            item(Icons.settings_outlined, l10n.settingsTitle, AppRoutes.settings),
          ],
        ),
      ),
    );
  }
}
