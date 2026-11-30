import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/generated/app_localizations.dart';

/// Opens a tel:, mailto: or web link. Shows a message instead of crashing
/// when the phone has no app for it.
Future<void> openLink(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = AppLocalizations.of(context).couldNotOpen(uri.path.isEmpty ? uri.toString() : uri.path);
  var ok = false;
  try {
    ok = await launchUrl(uri);
  } catch (_) {
    ok = false;
  }
  if (!ok) messenger?.showSnackBar(SnackBar(content: Text(message)));
}

Uri telUri(String number) => Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
