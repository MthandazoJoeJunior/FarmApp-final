import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/brand_mark.dart';
import '../privacy/privacy.dart';

/// First launch only: three short pages, then region selection.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The consent screen comes first until the farmer has agreed to this version.
  void _chooseRegion() => ref.read(appSettingsProvider).privacyAccepted == privacyVersion
      ? context.push('${AppRoutes.regionPicker}?onboarding=1')
      : context.push(AppRoutes.consent);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pages = [
      (Icons.eco_outlined, l10n.onboarding1Title, l10n.onboarding1Body),
      (Icons.water_drop_outlined, l10n.onboarding2Title, l10n.onboarding2Body),
      (Icons.support_agent_outlined, l10n.onboarding3Title, l10n.onboarding3Body),
    ];
    final last = _page == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            children: [
              Row(
                children: [
                  const BrandMark(size: 40),
                  const SizedBox(width: Spacing.md),
                  Expanded(child: Text(l10n.appTitle, style: theme.textTheme.titleLarge)),
                  if (!last) TextButton(onPressed: _chooseRegion, child: Text(l10n.onboardingSkip)),
                ],
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final (icon, title, body) in pages)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 72,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Icon(icon, size: 72, color: theme.colorScheme.onPrimaryContainer),
                          ),
                          const SizedBox(height: Spacing.xxl),
                          Text(title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                          const SizedBox(height: Spacing.md),
                          Text(body, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                        ],
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(Spacing.xs),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: last
                      ? _chooseRegion
                      : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          ),
                  child: Text(last ? l10n.onboardingStart : l10n.onboardingNext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
