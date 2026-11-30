import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/generated/app_localizations.dart';

/// Sends the Android back button (and predictive back) to a fixed parent
/// route, the way the original app did with `pushReplacementNamed`.
class BackTo extends StatelessWidget {
  const BackTo({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(location);
      },
      child: child,
    );
  }
}

/// Asks "Are you sure?" before the back button closes the app.
class ExitGuard extends StatelessWidget {
  const ExitGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final exit = await confirmExit(context);
        if (exit) await SystemNavigator.pop();
      },
      child: child,
    );
  }

  static Future<bool> confirmExit(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.exitDialogTitle),
        content: Text(l10n.exitDialogBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.no)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.yes)),
        ],
      ),
    );
    return result ?? false;
  }
}
