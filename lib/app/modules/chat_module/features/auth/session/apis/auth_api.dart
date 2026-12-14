import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/constants/api_paths.dart';
import '../../../../../../core/network/network.dart';
import '../../../../../../shared/models/token_pair_response.dart';
import '../../../../../../shared/models/user_profile.dart';
import '../../../../../../core/utils/json_parse.dart';
import '../models/auth_countries.dart';
import '../models/auth_models.dart';

final authApiProvider = Provider<AuthApi>(
  (ref) => AuthApi(ref.watch(dioProvider)),
);

class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<RegisterStartResponse> register(PhoneAuthRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.register,
      data: request.toJson(),
    );
    return RegisterStartResponse.fromJson(response.data ?? {});
  }

  Future<RegisterVerifyResponse> verifyRegistration(
    OtpVerifyRequest request,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.registerVerify,
      data: request.toJson(),
    );
    return RegisterVerifyResponse.fromJson(response.data ?? {});
  }

  Future<LoginStartResponse> login(PhoneAuthRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.login,
      data: request.toJson(),
    );
    return LoginStartResponse.fromJson(response.data ?? {});
  }

  Future<LoginVerifyResponse> verifyLogin(OtpVerifyRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.loginVerify,
      data: request.toJson(),
    );
    return LoginVerifyResponse.fromJson(response.data ?? {});
  }

  Future<UserProfile> me() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.me);
    return UserProfile.fromJson(response.data ?? {});
  }

  Future<TokenPairResponse> refresh(RefreshTokenRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.refresh,
      data: request.toJson(),
    );
    return TokenPairResponse.fromJson(response.data ?? {});
  }

  Future<MessageResponse> logout(RefreshTokenRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.logout,
      data: request.toJson(),
    );
    return MessageResponse.fromJson(response.data ?? {});
  }

  Future<EmailStatusResponse> bindEmail(EmailBindRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.emailBind,
      data: request.toJson(),
    );
    return EmailStatusResponse.fromJson(response.data ?? {});
  }

  Future<EmailStatusResponse> verifyEmail(EmailVerifyRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.emailVerify,
      data: request.toJson(),
    );
    return EmailStatusResponse.fromJson(response.data ?? {});
  }

  Future<EmailStatusResponse> resendEmailCode() async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.emailResend,
      data: const <String, dynamic>{},
    );
    return EmailStatusResponse.fromJson(response.data ?? {});
  }

  Future<List<AuthCountry>> countries() async {
    final response = await _dio.get<dynamic>(ApiPaths.countries);
    return [
      for (final item in _countryRows(response.data))
        if ((jsonString(item['country_code']) ?? '').isNotEmpty)
          AuthCountry.fromJson(item),
    ];
  }

  Future<MessageResponse> health() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.health);
    return MessageResponse.fromJson(response.data ?? {});
  }
}

List<Map<String, dynamic>> _countryRows(Object? data) {
  if (data is List) return jsonMapList(data);
  final map = jsonMap(data);
  if (map == null) return const [];
  for (final key in ['countries', 'items', 'data']) {
    final rows = jsonMapList(map[key]);
    if (rows.isNotEmpty) return rows;
  }
  if (map.containsKey('country_code')) return [map];
  return const [];
}
