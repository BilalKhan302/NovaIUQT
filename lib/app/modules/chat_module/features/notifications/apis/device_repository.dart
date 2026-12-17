import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/network/network.dart';
import '../../../../../core/storage/preferences_service.dart';
import '../../../../../core/storage/storage_providers.dart';
import '../models/device_models.dart';
import 'device_api.dart';

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return DeviceRepository(
    ref.watch(deviceApiProvider),
    ref.watch(preferencesServiceProvider),
  );
});

class DeviceRepository {
  DeviceRepository(this._api, this._preferences);

  final DeviceApi _api;
  final PreferencesService _preferences;
  String? _posted;

  Future<RegisteredDevice?> register({
    required String userId,
    required String registrationId,
    required String platform,
  }) async {
    if (userId.isEmpty || registrationId.isEmpty) return null;
    if (platform != 'android' && platform != 'ios') return null;
    final binding = '$userId|$registrationId';
    if (_posted == binding) return null;
    final deviceId = await _preferences.loadOrCreateDeviceId(platform);
    final registered = await guardApi(
      () => _api.register(
        deviceId: deviceId,
        token: registrationId,
        platform: platform,
      ),
    );
    _posted = binding;
    return registered;
  }

  Future<void> unregister() async {
    final deviceId = _preferences.deviceId;
    if (deviceId == null || deviceId.isEmpty) {
      _posted = null;
      return;
    }
    try {
      await guardApi(() => _api.unregister(deviceId));
    } on AppFailure catch (failure) {
      if (failure.code != FailureCode.notFound) rethrow;
    }
    _posted = null;
  }
}
