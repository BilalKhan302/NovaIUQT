import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/network/network.dart';
import 'chat_media_api.dart';
import 'media_upload_response.dart';

final chatMediaRepositoryProvider = Provider<ChatMediaRepository>((ref) {
  return ChatMediaRepository(ref.watch(chatMediaApiProvider));
});

class ChatMediaRepository {
  ChatMediaRepository(this._api);

  final ChatMediaApi _api;
  final Map<String, Uint8List> _imageCache = {};

  Future<MediaUploadResponse> upload(
    String filePath,
    String filename, {
    void Function(int sent, int total)? onProgress,
  }) {
    return guardApi(
      () => _api.upload(filePath, filename, onProgress: onProgress),
    );
  }

  Future<Uint8List> download(String mediaId, {bool cacheImage = false}) {
    return guardApi(() async {
      if (cacheImage) {
        final cached = _imageCache[mediaId];
        if (cached != null) return cached;
      }
      final bytes = await _api.download(mediaId);
      if (cacheImage) {
        if (_imageCache.length >= 12) {
          _imageCache.remove(_imageCache.keys.first);
        }
        _imageCache[mediaId] = bytes;
      }
      return bytes;
    });
  }
}
