import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/chat_screen.dart';
import '../features/crop_guides/crop_guide_screen.dart';
import '../features/crop_guides/crops_screen.dart';
import '../features/crop_guides/soil_lime_screen.dart';
import '../features/crop_scan/scan_screen.dart';
import '../features/home/home_screen.dart';
import '../features/more/about_screen.dart';
import '../features/more/more_screen.dart';
import '../features/more/settings_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/region/region_picker_screen.dart';
import '../features/support/contacts_screen.dart';
import '../features/support/help_support_screen.dart';
import '../features/farm/presentation/farm_screen.dart';
import '../features/weather/presentation/rain_gauge_form_screen.dart';
import '../features/weather/presentation/weather_screen.dart';
import '../features/seeds/presentation/variety_detail_screen.dart';
import '../features/seeds/presentation/variety_finder_screen.dart';
import '../features/growth/presentation/causes_screen.dart';
import '../features/growth/presentation/measure_screen.dart';
import '../features/growth/presentation/planting_detail_screen.dart';
import '../features/growth/presentation/planting_form_screen.dart';
import '../features/growth/presentation/scan_result_screen.dart';
import '../features/growth/presentation/survey_screen.dart';
import '../features/growth/data/photo_service.dart';
import '../features/health/presentation/health_capture_screen.dart';
import '../features/health/presentation/health_result_screen.dart';
import '../features/health/presentation/symptom_checker_screen.dart';
import '../features/privacy/privacy.dart';
import 'shell.dart';

/// Route paths.
abstract final class AppRoutes {
  static const onboarding = '/welcome';
  static const consent = '/consent';
  static const privacy = '/privacy';
  static const regionPicker = '/region';
  static const home = '/home';
  static const crops = '/crops';
  static const soilAndLime = '/crops/soil-and-lime';
  static const scan = '/scan';
  static const chat = '/chat';
  static const more = '/more';
  static const contacts = '/more/contacts';
  static const help = '/more/help';
  static const about = '/more/about';
  static const settings = '/more/settings';
  static const weather = '/weather';
  static const rainGauge = '/weather/rain-gauge';
  static const farm = '/farm';

  static const varietyFinder = '/crops/variety-finder';

  static String crop(String cropId) => '/crops/$cropId';
  static String variety(String varietyId) => '/crops/variety/$varietyId';

  // Growth check (Scan tab).
  static const newPlanting = '/scan/planting/new';
  /// Health check capture, optionally for a planting (pre-fills the crop).
  static String healthCheck({String? plantingId, String? cropId}) {
    final q = {'planting': ?plantingId, 'crop': ?cropId};
    return q.isEmpty ? '/scan/health' : Uri(path: '/scan/health', queryParameters: q).toString();
  }

  static String healthResult(String scanId) => '/scan/health/result/$scanId';
  static String symptomChecker(String? cropId) =>
      cropId == null ? '/scan/health/symptoms' : '/scan/health/symptoms?crop=$cropId';
  static String planting(String id) => '/scan/planting/$id';
  static String editPlanting(String id) => '/scan/planting/$id/edit';
  static String measure(String id) => '/scan/planting/$id/measure';
  static String growthResult(String scanId) => '/scan/check/$scanId';
  static String survey(String scanId) => '/scan/check/$scanId/survey';
  static String causes(String scanId) => '/scan/check/$scanId/causes';

  /// Expert directory, the farmer's [district] first; with [scanId] each
  /// contact can be sent that Health check.
  static String contactsFor(String? district, {String? scanId}) => district == null && scanId == null
      ? contacts
      : Uri(path: contacts, queryParameters: {'district': ?district, 'scan': ?scanId}).toString();
}

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Five tabs, each with its own stack (`StatefulShellRoute.indexedStack`).
/// Onboarding and the region picker sit above the tabs on the root navigator.
///
/// Move around with `context.go` (switch place) or `context.push` (open a
/// page on top, so back returns). Do not bypass go_router with raw Navigator calls.
GoRouter buildRouter({required String initialLocation, required bool Function() isSetUp}) => GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      redirect: (context, state) {
        final path = state.uri.path;
        final open = path == AppRoutes.onboarding ||
            path == AppRoutes.regionPicker ||
            path == AppRoutes.consent ||
            path == AppRoutes.privacy;
        if (!isSetUp() && !open) return AppRoutes.onboarding;
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(path: AppRoutes.consent, builder: (context, state) => const ConsentScreen()),
        GoRoute(
          path: AppRoutes.privacy,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const PrivacyPolicyScreen(),
        ),
        GoRoute(
          path: AppRoutes.regionPicker,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              RegionPickerScreen(fromOnboarding: state.uri.queryParameters['onboarding'] == '1'),
        ),
        // Opened on top of the tabs from Home, a crop guide or More; back returns there.
        GoRoute(
          path: AppRoutes.weather,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const WeatherScreen(),
          routes: [
            GoRoute(
              path: 'rain-gauge',
              parentNavigatorKey: rootNavigatorKey,
              builder: (context, state) => const RainGaugeFormScreen(),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.farm,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const FarmScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.home, builder: (context, state) => const HomeScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.crops,
                builder: (context, state) => const CropsScreen(),
                routes: [
                  GoRoute(path: 'soil-and-lime', builder: (context, state) => const SoilLimeScreen()),
                  GoRoute(path: 'variety-finder', builder: (context, state) => const VarietyFinderScreen()),
                  GoRoute(
                    path: 'variety/:varietyId',
                    builder: (context, state) => VarietyDetailScreen(varietyId: state.pathParameters['varietyId']!),
                  ),
                  GoRoute(
                    path: ':cropId',
                    builder: (context, state) => CropGuideScreen(cropId: state.pathParameters['cropId']!),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.scan,
                builder: (context, state) => const ScanScreen(),
                routes: [
                  GoRoute(
                    path: 'health',
                    builder: (context, state) => HealthCaptureScreen(
                      plantingId: state.uri.queryParameters['planting'],
                      cropId: state.uri.queryParameters['crop'],
                      mockScenario: state.uri.queryParameters['scenario'],
                    ),
                    routes: [
                      GoRoute(
                        path: 'result/:scanId',
                        builder: (context, state) => HealthResultScreen(scanId: state.pathParameters['scanId']!),
                      ),
                      GoRoute(
                        path: 'symptoms',
                        builder: (context, state) => SymptomCheckerScreen(cropId: state.uri.queryParameters['crop']),
                      ),
                    ],
                  ),
                  GoRoute(path: 'planting/new', builder: (context, state) => const PlantingFormScreen()),
                  GoRoute(
                    path: 'planting/:plantingId',
                    builder: (context, state) => PlantingDetailScreen(plantingId: state.pathParameters['plantingId']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => PlantingFormScreen(plantingId: state.pathParameters['plantingId']),
                      ),
                      GoRoute(
                        path: 'measure',
                        builder: (context, state) => MeasureScreen(
                          plantingId: state.pathParameters['plantingId']!,
                          initialPhoto: state.extra is PreparedPhoto ? state.extra! as PreparedPhoto : null,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'check/:scanId',
                    builder: (context, state) => ScanResultScreen(scanId: state.pathParameters['scanId']!),
                    routes: [
                      GoRoute(
                        path: 'survey',
                        builder: (context, state) => SurveyScreen(scanId: state.pathParameters['scanId']!),
                      ),
                      GoRoute(
                        path: 'causes',
                        builder: (context, state) => CausesScreen(scanId: state.pathParameters['scanId']!),
                      ),
                    ],
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              // Screens opened from the chat sit on the Chat tab's own stack, so back returns to the chat.
              GoRoute(
                path: AppRoutes.chat,
                builder: (context, state) => const ChatScreen(),
                routes: [
                  GoRoute(path: 'variety-finder', builder: (context, state) => const VarietyFinderScreen()),
                  GoRoute(path: 'soil-and-lime', builder: (context, state) => const SoilLimeScreen()),
                  GoRoute(
                    path: 'variety/:varietyId',
                    builder: (context, state) => VarietyDetailScreen(varietyId: state.pathParameters['varietyId']!),
                  ),
                  GoRoute(
                    path: 'crops/:cropId',
                    builder: (context, state) => CropGuideScreen(cropId: state.pathParameters['cropId']!),
                  ),
                  GoRoute(
                    path: 'contacts',
                    builder: (context, state) => ContactsScreen(
                      district: state.uri.queryParameters['district'],
                      scanId: state.uri.queryParameters['scan'],
                    ),
                  ),
                  GoRoute(path: 'help', builder: (context, state) => const HelpSupportScreen()),
                  GoRoute(
                    path: 'health',
                    builder: (context, state) => HealthCaptureScreen(
                      cropId: state.uri.queryParameters['crop'],
                      plantingId: state.uri.queryParameters['planting'],
                      returnResult: true,
                    ),
                    routes: [
                      GoRoute(
                        path: 'result/:scanId',
                        builder: (context, state) => HealthResultScreen(scanId: state.pathParameters['scanId']!),
                      ),
                    ],
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'contacts',
                    builder: (context, state) => ContactsScreen(
                      district: state.uri.queryParameters['district'],
                      scanId: state.uri.queryParameters['scan'],
                    ),
                  ),
                  GoRoute(path: 'help', builder: (context, state) => const HelpSupportScreen()),
                  GoRoute(path: 'about', builder: (context, state) => const AboutScreen()),
                  GoRoute(path: 'settings', builder: (context, state) => const SettingsScreen()),
                ],
              ),
            ]),
          ],
        ),
      ],
    );
