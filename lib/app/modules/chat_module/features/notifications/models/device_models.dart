import '../../../../../core/utils/json_parse.dart';

class RegisteredDevice {
  const RegisteredDevice({
    required this.id,
    required this.deviceId,
    required this.platform,
    required this.token,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String deviceId;
  final String platform;
  final String token;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory RegisteredDevice.fromJson(Map<String, dynamic> json) {
    return RegisteredDevice(
      id: jsonString(json['id']) ?? '',
      deviceId: jsonString(json['device_id']) ?? '',
      platform: jsonString(json['platform']) ?? '',
      token: jsonString(json['token']) ?? '',
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
    );
  }
}

class DevicePage {
  const DevicePage({required this.items});

  final List<RegisteredDevice> items;

  factory DevicePage.fromJson(Map<String, dynamic> json) {
    return DevicePage(
      items: [
        for (final item in jsonMapList(json['items']))
          RegisteredDevice.fromJson(item),
      ],
    );
  }
}
