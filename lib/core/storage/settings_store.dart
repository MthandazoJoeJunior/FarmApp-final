import 'package:shared_preferences/shared_preferences.dart';

/// Small user settings kept on the phone.
class SettingsStore {
  SettingsStore({SharedPreferencesAsync? prefs}) : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _regionKey = 'selected_region_id';
  static const _onboardingKey = 'onboarding_done';

  Future<String?> selectedRegionId() => _prefs.getString(_regionKey);

  Future<void> setSelectedRegionId(String regionId) => _prefs.setString(_regionKey, regionId);

  Future<bool> onboardingDone() async => await _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingDone(bool done) => _prefs.setBool(_onboardingKey, done);
}
