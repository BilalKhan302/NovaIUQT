import 'dart:convert';
import 'dart:math';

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

  /// Conversation id → last message id at the time the chat was deleted locally.
  Map<String, String> get hiddenChats {
    final raw = _preferences.getString(StorageKeys.hiddenChats);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> setHiddenChats(Map<String, String> chats) {
    return _preferences.setString(StorageKeys.hiddenChats, jsonEncode(chats));
  }

  Map<String, dynamic>? get cachedProfile {
    final raw = _preferences.getString(StorageKeys.cachedProfile);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      return null;
    }
  }

  Future<void> setCachedProfile(Map<String, dynamic> profile) {
    return _preferences.setString(
      StorageKeys.cachedProfile,
      jsonEncode(profile),
    );
  }

  Future<void> clearCachedProfile() {
    return _preferences.remove(StorageKeys.cachedProfile);
  }

  bool get privacyAccepted {
    return _preferences.getBool(StorageKeys.privacyAccepted) ?? false;
  }

  Future<void> setPrivacyAccepted(bool value) {
    return _preferences.setBool(StorageKeys.privacyAccepted, value);
  }

  String? get deviceId => _preferences.getString(StorageKeys.deviceId);

  String? readPendingDeliveryAcks() {
    return _preferences.getString(StorageKeys.pendingDeliveryAcks);
  }

  Future<void> writePendingDeliveryAcks(String value) {
    return _preferences.setString(StorageKeys.pendingDeliveryAcks, value);
  }

  /// Stable per install. Survives logout so the same phone updates one row.
  Future<String> loadOrCreateDeviceId(String platform) async {
    final existing = _preferences.getString(StorageKeys.deviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _installDeviceId(platform);
    await _preferences.setString(StorageKeys.deviceId, created);
    return created;
  }
}

String _installDeviceId(String platform) {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  final uuid =
      '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  return 'flutter-$platform-$uuid';
}
