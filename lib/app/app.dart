import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/generated/app_localizations.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class EasyFarmApp extends StatefulWidget {
  const EasyFarmApp({super.key, this.initialLocation = AppRoutes.selectRegion});

  final String initialLocation;

  @override
  State<EasyFarmApp> createState() => _EasyFarmAppState();
}

class _EasyFarmAppState extends State<EasyFarmApp> {
  late final GoRouter _router = buildRouter(initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildAppTheme(context),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }
}
