import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/generated/app_localizations.dart';

/// On a tab root other than Home, the back button goes to the Home tab.
///
/// Only the tab's root page uses this; pages pushed on top of it pop normally.
class BackToHomeTab extends StatelessWidget {
  const BackToHomeTab({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) StatefulNavigationShell.of(context).goBranch(0);
      },
      child: child,
    );
  }
}

/// On Home: the first back press shows a SnackBar, a second press within
/// [window] closes the app.
class DoubleBackToExit extends StatefulWidget {
  const DoubleBackToExit({super.key, required this.child, this.window = const Duration(seconds: 2)});

  final Widget child;
  final Duration window;

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit> {
  DateTime? _lastPress;

  void _onBack() {
    final now = DateTime.now();
    final last = _lastPress;
    if (last != null && now.difference(last) <= widget.window) {
      SystemNavigator.pop();
      return;
    }
    _lastPress = now;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).pressBackAgainToExit),
        duration: widget.window,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: widget.child,
    );
  }
}

/// Asks "Discard your answers?" before leaving a form with unsaved input.
class DiscardChangesGuard extends StatelessWidget {
  const DiscardChangesGuard({super.key, required this.isDirty, required this.child});

  final bool isDirty;
  final Widget child;

  static Future<bool> confirm(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardTitle),
        content: Text(l10n.discardBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.keepEditing)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.discard)),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await confirm(context)) navigator.pop();
      },
      child: child,
    );
  }
}
