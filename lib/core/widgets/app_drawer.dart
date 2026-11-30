import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../l10n/generated/app_localizations.dart';

/// Side menu shown on the region selection screens.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 100,
            child: DrawerHeader(
              decoration: const BoxDecoration(color: AppColors.primary),
              child: Text(
                l10n.appTitle,
                style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            title: Text(l10n.drawerHome),
            leading: const Icon(Icons.home),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            title: Text(l10n.drawerContactUs),
            leading: const Icon(Icons.contact_phone),
            onTap: () => context.go(AppRoutes.contacts),
          ),
          ListTile(
            title: Text(l10n.drawerHelpSupport),
            leading: const Icon(Icons.contact_support),
            onTap: () => context.go(AppRoutes.help),
          ),
        ],
      ),
    );
  }
}
