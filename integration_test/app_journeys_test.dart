// The main journeys on a real phone or emulator:
//   flutter test integration_test/app_journeys_test.dart -d <device>
// Network, camera, location and notifications are faked, so it runs in
// airplane mode too. Uses the real asset bundle.
import 'package:flutter/services.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers.dart';
import '../test/journeys/journeys.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  defaultTestBundle = () => rootBundle;
  journeys();
}
