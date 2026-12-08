import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/network/network.dart';
import '../models/public_user.dart';

final userApiProvider = Provider<UserApi>(
  (ref) => UserApi(ref.watch(dioProvider)),
);

class UserApi {
  UserApi(this._dio);

  final Dio _dio;

  Future<PublicUser> searchByUsername(String username) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.userSearch,
      queryParameters: {'username': username},
    );
    return PublicUser.fromJson(response.data ?? {});
  }

  Future<PublicUser> searchByPhone({
    required String countryCode,
    required String phoneNumber,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.userSearch,
      queryParameters: {
        'country_code': countryCode,
        'phone_number': phoneNumber,
      },
    );
    return PublicUser.fromJson(response.data ?? {});
  }
}
