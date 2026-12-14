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

  Future<UsernameCheckResponse> checkUsername(String username) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.usernameCheck,
      queryParameters: {'username': username},
    );
    return UsernameCheckResponse.fromJson(response.data ?? {});
  }
}
