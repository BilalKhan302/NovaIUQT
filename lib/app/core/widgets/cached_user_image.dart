import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';

import '../config/app_config.dart';
import '../network/network.dart';

String? absoluteMediaUrl(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
  if (raw.startsWith('/')) return '${AppConfig.apiBaseUrl}$raw';
  return null;
}

ImageProvider cachedUserImage(String raw, {int maxSide = 256}) {
  final url = absoluteMediaUrl(raw) ?? raw;
  final token = AccessTokenCache.value;
  return CachedNetworkImageProvider(
    url,
    cacheKey: url,
    maxWidth: maxSide,
    maxHeight: maxSide,
    headers: token == null || token.isEmpty
        ? null
        : {'Authorization': 'Bearer $token'},
  );
}

Future<void> evictUserImage(String? raw) async {
  final url = absoluteMediaUrl(raw);
  if (url == null) return;
  await CachedNetworkImage.evictFromCache(url);
}
