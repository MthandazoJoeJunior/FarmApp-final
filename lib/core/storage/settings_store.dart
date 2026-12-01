import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small user settings kept on the phone.
class SettingsStore {
  SettingsStore({SharedPreferencesAsync? prefs}) : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _regionKey = 'selected_region_id';
  static const _onboardingKey = 'onboarding_done';
  static const _themeKey = 'theme_mode';
  static const _alertsKey = 'weather_alerts';
  static const _voiceKey = 'chat_voice_input';
  static const _privacyKey = 'privacy_accepted_version';

  Future<String?> selectedRegionId() => _prefs.getString(_regionKey);

  Future<void> setSelectedRegionId(String regionId) => _prefs.setString(_regionKey, regionId);

  Future<bool> onboardingDone() async => await _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingDone(bool done) => _prefs.setBool(_onboardingKey, done);

  Future<ThemeMode> themeMode() async {
    final name = await _prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere((m) => m.name == name, orElse: () => ThemeMode.system);
  }

  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  Future<bool> weatherAlerts() async => await _prefs.getBool(_alertsKey) ?? false;

  Future<void> setWeatherAlerts(bool on) => _prefs.setBool(_alertsKey, on);

  Future<bool> voiceInput() async => await _prefs.getBool(_voiceKey) ?? false;

  Future<void> setVoiceInput(bool on) => _prefs.setBool(_voiceKey, on);

  Future<String?> privacyAccepted() => _prefs.getString(_privacyKey);

  Future<void> setPrivacyAccepted(String version) => _prefs.setString(_privacyKey, version);

  /// "Delete my data": every setting goes back to first-launch values.
  Future<void> clearAll() => _prefs.clear();
}
