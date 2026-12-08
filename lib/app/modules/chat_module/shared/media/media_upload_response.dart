import 'package:iuqt/app/core/utils/json_parse.dart';

class MediaUploadResponse {
  const MediaUploadResponse({
    required this.mediaId,
    required this.category,
    required this.mimeType,
    required this.fileSize,
    required this.url,
  });

  final String mediaId;
  final String category;
  final String mimeType;
  final int fileSize;
  final String url;

  factory MediaUploadResponse.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['media_id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Upload response is missing media_id');
    }
    return MediaUploadResponse(
      mediaId: id,
      category: jsonString(json['category']) ?? '',
      mimeType: jsonString(json['mime_type']) ?? '',
      fileSize: jsonInt(json['file_size']) ?? 0,
      url: jsonString(json['url']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'media_id': mediaId,
    'category': category,
    'mime_type': mimeType,
    'file_size': fileSize,
    'url': url,
  };
}
