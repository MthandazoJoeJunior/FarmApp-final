import 'package:go_router/go_router.dart';

import '../features/crop_guides/crop_guide_screen.dart';
import '../features/crop_guides/soil_lime_screen.dart';
import '../features/home/region_home_screen.dart';
import '../features/region/manual_region_screen.dart';
import '../features/region/region_select_screen.dart';
import '../features/support/contacts_screen.dart';
import '../features/support/help_support_screen.dart';

/// Route paths. Region ids are `I`, `IIA`, `IIB`, `III`, `IV`, `V`.
abstract final class AppRoutes {
  static const selectRegion = '/';
  static const manualRegion = '/region-manual';
  static const contacts = '/contacts';
  static const help = '/help';
  static const soilAndLime = '/soil-and-lime';

  static String region(String regionId) => '/region/$regionId';
  static String regionCrop(String regionId, String cropId) => '/region/$regionId/crop/$cropId';
  static String crop(String cropId) => '/crop/$cropId';
}

/// Navigation mirrors the original app: moving between pages replaces the
/// page (`go`), and each page sends the back button to a fixed parent.
GoRouter buildRouter({String initialLocation = AppRoutes.selectRegion}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: AppRoutes.selectRegion,
          builder: (context, state) => const RegionSelectScreen(),
        ),
        GoRoute(
          path: AppRoutes.manualRegion,
          builder: (context, state) => const ManualRegionScreen(),
        ),
        GoRoute(
          path: '/region/:regionId',
          builder: (context, state) => RegionHomeScreen(regionId: state.pathParameters['regionId']!),
          routes: [
            GoRoute(
              path: 'crop/:cropId',
              builder: (context, state) => CropGuideScreen(
                cropId: state.pathParameters['cropId']!,
                regionId: state.pathParameters['regionId'],
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/crop/:cropId',
          builder: (context, state) => CropGuideScreen(cropId: state.pathParameters['cropId']!),
        ),
        GoRoute(
          path: AppRoutes.soilAndLime,
          builder: (context, state) => const SoilLimeScreen(),
        ),
        GoRoute(
          path: AppRoutes.contacts,
          builder: (context, state) => const ContactsScreen(),
        ),
        GoRoute(
          path: AppRoutes.help,
          builder: (context, state) => const HelpSupportScreen(),
        ),
      ],
    );
