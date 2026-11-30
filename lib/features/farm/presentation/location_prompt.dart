import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../data/location_service.dart';
import '../farm_providers.dart';

/// Explains why in plain language, then asks the phone for its location.
/// Returns null (and shows a message) if the farmer says no or it fails.
Future<(double, double)?> askForLocation(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.place_outlined),
      title: Text(l10n.locationRationaleTitle),
      content: Text(l10n.locationRationaleBody),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.notNow)),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.allow)),
      ],
    ),
  );
  if (ok != true) return null;
  messenger.showSnackBar(SnackBar(content: Text(l10n.locationFinding), duration: const Duration(seconds: 2)));
  final LocationOutcome result = await ref.read(locationServiceProvider).current();
  messenger.hideCurrentSnackBar();
  if (!result.ok) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.locationDenied)));
    return null;
  }
  return (result.latitude!, result.longitude!);
}
