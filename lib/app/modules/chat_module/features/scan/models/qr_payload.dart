import 'package:iuqt/app/core/config/app_config.dart';

sealed class QrCode {
  const QrCode();
}

class QrUserCode extends QrCode {
  const QrUserCode(this.username);

  final String username;
}

class QrGroupCode extends QrCode {
  const QrGroupCode({required this.id, this.name = '', this.image = ''});

  final String id;
  final String name;
  final String image;
}

QrCode? parseQrCode(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || uri.scheme != 'iuqt') return null;
  if (uri.host == 'user') {
    final username = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.trim();
    if (username.isEmpty) return null;
    return QrUserCode(username);
  }
  if (uri.host == 'group') {
    final id = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.trim();
    if (id.isEmpty) return null;
    return QrGroupCode(
      id: id,
      name: uri.queryParameters['name'] ?? '',
      image: uri.queryParameters['image'] ?? '',
    );
  }
  return null;
}

String userQrPayload(
  String username, {
  String? id,
  String? name,
  String? image,
}) {
  return Uri(
    scheme: 'iuqt',
    host: 'user',
    pathSegments: [username],
    queryParameters: {
      if (id != null && id.isNotEmpty) 'id': id,
      if (name != null && name.isNotEmpty) 'name': name,
      if (image != null && image.isNotEmpty) 'image': image,
    },
  ).toString();
}

String groupQrPayload({required String id, required String name, String? image}) {
  return Uri(
    scheme: 'iuqt',
    host: 'group',
    pathSegments: [id],
    queryParameters: {
      if (name.isNotEmpty) 'name': name,
      if (image != null && image.isNotEmpty) 'image': image,
    },
  ).toString();
}

String scanImageUrl(String? path) {
  if (path == null || path.isEmpty) return '';
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return path;
}
