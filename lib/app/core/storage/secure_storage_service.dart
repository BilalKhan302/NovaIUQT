import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';

abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class FlutterSecureStore implements SecureStore {
  FlutterSecureStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

class MemorySecureStore implements SecureStore {
  final Map<String, String> _values = {};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<void> deleteAll() async => _values.clear();

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      _values.remove(key);
      return;
    }
    _values[key] = value;
  }
}

class SecureStorageService {
  SecureStorageService(this._store);

  final SecureStore _store;

  Future<String?> readAccessToken() => _store.read(StorageKeys.accessToken);

  Future<String?> readRefreshToken() => _store.read(StorageKeys.refreshToken);

  Future<String?> readSessionId() => _store.read(StorageKeys.sessionId);

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    DateTime? accessTokenExpiresAt,
    DateTime? refreshTokenExpiresAt,
    String? sessionId,
  }) async {
    await _store.write(StorageKeys.accessToken, accessToken);
    await _store.write(StorageKeys.refreshToken, refreshToken);
    await _store.write(
      StorageKeys.accessTokenExpiresAt,
      accessTokenExpiresAt?.toUtc().toIso8601String(),
    );
    await _store.write(
      StorageKeys.refreshTokenExpiresAt,
      refreshTokenExpiresAt?.toUtc().toIso8601String(),
    );
    if (sessionId != null && sessionId.isNotEmpty) {
      await _store.write(StorageKeys.sessionId, sessionId);
    }
  }

  Future<void> clearSession() async {
    await _store.delete(StorageKeys.accessToken);
    await _store.delete(StorageKeys.refreshToken);
    await _store.delete(StorageKeys.accessTokenExpiresAt);
    await _store.delete(StorageKeys.refreshTokenExpiresAt);
    await _store.delete(StorageKeys.sessionId);
  }
}
