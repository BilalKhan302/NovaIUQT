import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

enum ThemePreference { system, light, dark }

class PreferencesService {
  PreferencesService(this._preferences);

  final SharedPreferences _preferences;

  ThemePreference get themePreference {
    return switch (_preferences.getString(StorageKeys.themeMode)) {
      'light' => ThemePreference.light,
      'dark' => ThemePreference.dark,
      _ => ThemePreference.system,
    };
  }

  ThemeMode get themeMode {
    return switch (themePreference) {
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
      ThemePreference.system => ThemeMode.system,
    };
  }

  Future<void> setThemePreference(ThemePreference preference) {
    final value = switch (preference) {
      ThemePreference.system => 'system',
      ThemePreference.light => 'light',
      ThemePreference.dark => 'dark',
    };
    return _preferences.setString(StorageKeys.themeMode, value);
  }

  /// Stored as `en` or `zh_CN`. Anything else falls back to English.
  String get localeCode {
    final stored = _preferences.getString(StorageKeys.localeCode);
    if (stored == 'zh_CN' || stored == 'zh') return 'zh_CN';
    return 'en';
  }

  Future<void> setLocaleCode(String code) {
    final normalized = code == 'zh' || code == 'zh_CN' ? 'zh_CN' : 'en';
    return _preferences.setString(StorageKeys.localeCode, normalized);
  }

  bool get onboardingComplete {
    return _preferences.getBool(StorageKeys.onboardingComplete) ?? false;
  }

  Future<void> setOnboardingComplete(bool value) {
    return _preferences.setBool(StorageKeys.onboardingComplete, value);
  }
}
