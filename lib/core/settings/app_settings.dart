import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/settings_store.dart';

/// User settings the whole app reacts to.
@immutable
class AppSettings {
  const AppSettings({
    this.regionId,
    this.onboardingDone = false,
    this.themeMode = ThemeMode.system,
    this.weatherAlerts = false,
    this.voiceInput = false,
    this.privacyAccepted,
  });

  /// Natural region id: I, IIA, IIB, III, IV or V. Null until chosen.
  final String? regionId;
  final bool onboardingDone;
  final ThemeMode themeMode;

  /// Optional weather notifications. Off by default.
  final bool weatherAlerts;

  /// Microphone button in the chat (speech to text). Off by default.
  final bool voiceInput;

  /// Version of the privacy notice the farmer agreed to (first-run consent).
  final String? privacyAccepted;

  /// Onboarding is finished only once a region has been chosen.
  bool get isSetUp => onboardingDone && regionId != null;

  AppSettings copyWith({
    String? regionId,
    bool? onboardingDone,
    ThemeMode? themeMode,
    bool? weatherAlerts,
    bool? voiceInput,
    String? privacyAccepted,
  }) =>
      AppSettings(
        regionId: regionId ?? this.regionId,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        themeMode: themeMode ?? this.themeMode,
        weatherAlerts: weatherAlerts ?? this.weatherAlerts,
        voiceInput: voiceInput ?? this.voiceInput,
        privacyAccepted: privacyAccepted ?? this.privacyAccepted,
      );

  static Future<AppSettings> load(SettingsStore store) async {
    try {
      return AppSettings(
        regionId: await store.selectedRegionId(),
        onboardingDone: await store.onboardingDone(),
        themeMode: await store.themeMode(),
        weatherAlerts: await store.weatherAlerts(),
        voiceInput: await store.voiceInput(),
        privacyAccepted: await store.privacyAccepted(),
      );
    } catch (_) {
      return const AppSettings();
    }
  }
}

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());

/// Settings loaded before `runApp`. Overridden in `main.dart` and in tests.
final initialSettingsProvider = Provider<AppSettings>((ref) => const AppSettings());

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(AppSettingsController.new);

class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  SettingsStore get _store => ref.read(settingsStoreProvider);

  /// Saves the region and marks onboarding as done.
  Future<void> chooseRegion(String regionId) async {
    state = state.copyWith(regionId: regionId, onboardingDone: true);
    await _save(() async {
      await _store.setSelectedRegionId(regionId);
      await _store.setOnboardingDone(true);
    });
  }

  Future<void> setWeatherAlerts(bool on) async {
    state = state.copyWith(weatherAlerts: on);
    await _save(() => _store.setWeatherAlerts(on));
  }

  Future<void> acceptPrivacy(String version) async {
    state = state.copyWith(privacyAccepted: version);
    await _save(() => _store.setPrivacyAccepted(version));
  }

  /// Back to first launch ("Delete my data").
  Future<void> resetAll() async {
    state = const AppSettings();
    await _save(_store.clearAll);
  }

  Future<void> setVoiceInput(bool on) async {
    state = state.copyWith(voiceInput: on);
    await _save(() => _store.setVoiceInput(on));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _save(() => _store.setThemeMode(mode));
  }

  /// Shows the welcome screens again on the next start. The current session
  /// is not interrupted, so only the stored flag changes.
  Future<void> replayOnboarding() => _save(() => _store.setOnboardingDone(false));

  Future<void> _save(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      // Settings still apply for this session if the phone storage fails.
    }
  }
}
