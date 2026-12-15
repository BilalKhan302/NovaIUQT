import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/constants/api_paths.dart';
import '../../../../../../core/network/network.dart';
import '../../../../../../shared/models/user_profile.dart';
import '../models/profile_models.dart';

final profileApiProvider = Provider<ProfileApi>((ref) {
  return ProfileApi(ref.watch(dioProvider));
});

class ProfileApi {
  ProfileApi(this._dio);

  final Dio _dio;

  Future<UserProfile> me() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.profileMe);
    return UserProfile.fromJson(response.data ?? {});
  }

  Future<UserProfile> update(UpdateProfileRequest request) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.profileMe,
      data: request.toJson(),
    );
    return UserProfile.fromJson(response.data ?? {});
  }

  Future<UserProfile> updateAvatar(String path, String filename) async {
    final name = filename.trim().isEmpty ? 'avatar.jpg' : filename.trim();
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(path, filename: name),
    });
    final response = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.profileMe,
      data: form,
      options: Options(contentType: null),
    );
    return UserProfile.fromJson(response.data ?? {});
  }

  Future<UsernameCheckResponse> checkUsername(String username) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.usernameCheck,
      queryParameters: {'username': username},
    );
    return UsernameCheckResponse.fromJson(response.data ?? {});
  }
}
