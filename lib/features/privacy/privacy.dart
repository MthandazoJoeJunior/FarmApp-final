import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/network/device_auth.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../chat/chat_providers.dart';
import '../farm/farm_providers.dart';
import '../growth/growth_providers.dart';
import '../health/health_providers.dart';
import '../weather/weather_providers.dart';

/// Version of the consent notice and privacy policy. Bump it when they change
/// in a way farmers must agree to again.
const privacyVersion = '2026-12-01';

final privacyPolicyProvider = FutureProvider<String>(
  (ref) => ref.watch(assetBundleProvider).loadString('assets/legal/privacy_policy.md'),
);

/// First run, before choosing a region: what Easy Farm collects, why, and how
/// to delete it, in plain words. Nothing is sent before the farmer agrees.
class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget item(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: Spacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: Spacing.xs),
                    Text(body, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(Spacing.xl),
                children: [
                  const Align(alignment: Alignment.centerLeft, child: BrandMark(size: 40)),
                  const SizedBox(height: Spacing.lg),
                  Text(l10n.consentTitle, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: Spacing.sm),
                  Text(l10n.consentIntro, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: Spacing.xl),
                  item(Icons.location_on_outlined, l10n.consentLocationTitle, l10n.consentLocationBody),
                  item(Icons.photo_camera_outlined, l10n.consentPhotosTitle, l10n.consentPhotosBody),
                  item(Icons.forum_outlined, l10n.consentChatTitle, l10n.consentChatBody),
                  item(Icons.phone_android_outlined, l10n.consentPhoneTitle, l10n.consentPhoneBody),
                  item(Icons.delete_outline, l10n.consentDeleteTitle, l10n.consentDeleteBody),
                  TextButton.icon(
                    key: const Key('readPrivacyPolicy'),
                    onPressed: () => context.push(AppRoutes.privacy),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(l10n.readPrivacyPolicy),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.xl),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('acceptPrivacy'),
                  onPressed: () async {
                    await ref.read(appSettingsProvider.notifier).acceptPrivacy(privacyVersion);
                    if (context.mounted) context.pushReplacement('${AppRoutes.regionPicker}?onboarding=1');
                  },
                  child: Text(l10n.consentAgree),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The full policy, from assets/legal/privacy_policy.md (headings, bullets, paragraphs).
class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.privacyTitle),
      body: AsyncValueView(
        value: ref.watch(privacyPolicyProvider),
        builder: (context, md) => ListView(
          padding: Spacing.screen,
          children: [
            for (final line in md.split('\n'))
              if (line.startsWith('# '))
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.lg, bottom: Spacing.xs),
                  child: Semantics(header: true, child: Text(line.substring(2), style: theme.textTheme.titleMedium)),
                )
              else if (line.startsWith('- '))
                Padding(
                  padding: const EdgeInsets.only(left: Spacing.sm, bottom: Spacing.xs),
                  child: Text('• ${line.substring(2)}', style: theme.textTheme.bodyMedium),
                )
              else if (line.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.sm),
                  child: Text(line, style: theme.textTheme.bodyMedium),
                ),
          ],
        ),
      ),
    );
  }
}

enum DeleteOutcome { done, serverQueued }

/// "Delete my data": asks the server to delete what it holds for this device,
/// wipes everything on the phone and returns the app to first launch. When
/// offline, the server request waits in the outbox with the old device token.
Future<DeleteOutcome> deleteMyData(WidgetRef ref) async {
  final api = ref.read(apiClientProvider);
  final store = ref.read(jsonStoreProvider);
  final token = await DeviceAuth(store).token();
  var serverDone = !api.config.live || token == null;
  if (!serverDone) {
    try {
      await api.delete<Object?>('/v1/device/data');
      serverDone = true;
    } catch (_) {
      serverDone = false;
    }
  }
  await ref.read(photoStoreProvider).deleteAll();
  await store.clear();
  if (!serverDone) {
    await ref.read(outboxProvider).add('DELETE', '/v1/device/data', headers: {'X-Device-Token': token!});
  }
  await ref.read(appSettingsProvider.notifier).resetAll();
  for (final p in [farmsProvider, growthProvider, healthProvider, chatProvider, rainGaugeProvider, weatherProvider]) {
    ref.invalidate(p);
  }
  return serverDone ? DeleteOutcome.done : DeleteOutcome.serverQueued;
}

/// Settings tile: confirm, delete, then back to the welcome screens.
class DeleteMyDataTile extends ConsumerWidget {
  const DeleteMyDataTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      key: const Key('deleteMyData'),
      leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
      title: Text(l10n.deleteDataTitle),
      subtitle: Text(l10n.deleteDataSubtitle),
      onTap: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.deleteDataTitle),
            content: Text(l10n.deleteDataBody),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
              FilledButton(
                key: const Key('confirmDeleteData'),
                style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.deleteDataConfirm),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        final router = GoRouter.of(context);
        final outcome = await deleteMyData(ref);
        messenger.showSnackBar(SnackBar(
          content: Text(outcome == DeleteOutcome.done ? l10n.deleteDataDone : l10n.deleteDataQueued),
        ));
        router.go(AppRoutes.onboarding);
      },
    );
  }
}
