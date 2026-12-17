import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/network/network.dart';
import '../models/device_models.dart';

final deviceApiProvider = Provider<DeviceApi>(
  (ref) => DeviceApi(ref.watch(dioProvider)),
);

class DeviceApi {
  DeviceApi(this._dio);

  final Dio _dio;

  Future<RegisteredDevice> register({
    required String deviceId,
    required String token,
    required String platform,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.devices,
      data: {
        'device_id': deviceId,
        'token': token,
        'platform': platform,
      },
    );
    return RegisteredDevice.fromJson(response.data ?? {});
  }

  Future<DevicePage> list() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.devices);
    return DevicePage.fromJson(response.data ?? {});
  }

  Future<void> unregister(String deviceId) async {
    await _dio.delete<Map<String, dynamic>>(ApiPaths.device(deviceId));
  }
}
