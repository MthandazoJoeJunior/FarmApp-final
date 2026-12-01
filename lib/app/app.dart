import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/settings/app_settings.dart';
import '../features/content/content_updates.dart';
import '../features/health/health_providers.dart';
import '../features/weather/weather_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class EasyFarmApp extends ConsumerStatefulWidget {
  const EasyFarmApp({super.key, this.initialLocation});

  /// Defaults to Home when set up, otherwise onboarding.
  final String? initialLocation;

  @override
  ConsumerState<EasyFarmApp> createState() => _EasyFarmAppState();
}

class _EasyFarmAppState extends ConsumerState<EasyFarmApp> {
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation ??
        (ref.read(appSettingsProvider).isSetUp ? AppRoutes.home : AppRoutes.onboarding),
    isSetUp: () => ref.read(appSettingsProvider).isSetUp,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    // Optional weather alerts (off by default); evaluates when weather loads.
    ref.watch(weatherAlertsProvider);
    ref.watch(healthQueueRunnerProvider);
    ref.watch(contentUpdateRunnerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }
}
