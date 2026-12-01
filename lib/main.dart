import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/settings/app_settings.dart';
import 'core/storage/local_db.dart';
import 'core/storage/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Nunito Sans font'], text);
  });
  await LocalDb.init();
  final settings = await AppSettings.load(SettingsStore());
  runApp(ProviderScope(
    overrides: [initialSettingsProvider.overrideWithValue(settings)],
    child: const EasyFarmApp(),
  ));

}
