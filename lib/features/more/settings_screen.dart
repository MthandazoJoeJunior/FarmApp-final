import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/common.dart';
import '../privacy/privacy.dart';
import '../weather/weather_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    final controller = ref.read(appSettingsProvider.notifier);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.settingsTitle),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
        children: [
          SectionHeader(title: l10n.settingsAppearance),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: mode,
              onChanged: (m) {
                if (m != null) controller.setThemeMode(m);
              },
              child: Column(
                children: [
                  for (final (m, label) in [
                    (ThemeMode.system, l10n.themeSystem),
                    (ThemeMode.light, l10n.themeLight),
                    (ThemeMode.dark, l10n.themeDark),
                  ])
                    RadioListTile<ThemeMode>(value: m, title: Text(label)),
                ],
              ),
            ),
          ),
          SectionHeader(title: l10n.weatherAlertsTitle),
          Card(
            child: SwitchListTile(
              key: const Key('weatherAlertsSwitch'),
              title: Text(l10n.weatherAlertsTitle),
              subtitle: Text(l10n.weatherAlertsBody),
              value: ref.watch(appSettingsProvider.select((s) => s.weatherAlerts)),
              onChanged: (on) async {
                if (!on) return controller.setWeatherAlerts(false);
                final messenger = ScaffoldMessenger.of(context);
                final allowed = await ref.read(notificationServiceProvider).requestPermission();
                if (allowed) {
                  await controller.setWeatherAlerts(true);
                } else {
                  messenger.showSnackBar(SnackBar(content: Text(l10n.weatherAlertsDenied)));
                }
              },
            ),
          ),
          SectionHeader(title: l10n.privacySettingsTitle),
          Card(
            child: Column(
              children: [
                ListTile(
                  key: const Key('privacyPolicyTile'),
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l10n.privacyTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.privacy),
                ),
                const DeleteMyDataTile(),
              ],
            ),
          ),
          SectionHeader(title: l10n.tabChat),
          Card(
            child: SwitchListTile(
              key: const Key('voiceInputSwitch'),
              title: Text(l10n.voiceInputTitle),
              subtitle: Text(l10n.voiceInputBody),
              value: ref.watch(appSettingsProvider.select((s) => s.voiceInput)),
              onChanged: controller.setVoiceInput,
            ),
          ),
          SectionHeader(title: l10n.settingsLanguage),
          Card(child: ListTile(leading: const Icon(Icons.translate), title: Text(l10n.settingsLanguageValue))),
          const SizedBox(height: Spacing.xl),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await controller.replayOnboarding();
              messenger.showSnackBar(SnackBar(content: Text(l10n.settingsReplayOnboardingDone)));
            },
            icon: const Icon(Icons.replay),
            label: Text(l10n.settingsReplayOnboarding),
          ),
        ],
      ),
    );
  }
}
