import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/constants/api_paths.dart';
import 'package:iuqt/app/core/network/network.dart';
import 'media_upload_response.dart';

final chatMediaApiProvider = Provider<ChatMediaApi>(
  (ref) => ChatMediaApi(ref.watch(dioProvider)),
);

class ChatMediaApi {
  ChatMediaApi(this._dio);

  final Dio _dio;

  Future<MediaUploadResponse> upload(
    String filePath,
    String filename, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: filename),
    });
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.mediaUpload,
      data: form,
      options: Options(contentType: null),
      onSendProgress: onProgress,
    );
    return MediaUploadResponse.fromJson(response.data ?? {});
  }

  Future<Uint8List> download(String mediaId) async {
    final response = await _dio.get<List<int>>(
      ApiPaths.media(mediaId),
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
