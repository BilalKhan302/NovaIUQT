import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/network/network.dart';
import '../../../../../../shared/models/token_pair_response.dart';
import '../../../../../../shared/models/user_profile.dart';
import '../models/auth_countries.dart';
import '../models/auth_models.dart';
import 'auth_api.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(authApiProvider));
});

class AuthRepository {
  AuthRepository(this._api);

  final AuthApi _api;

  Future<RegisterStartResponse> register(PhoneAuthRequest request) {
    return guardApi(() => _api.register(request));
  }

  Future<RegisterVerifyResponse> verifyRegistration(OtpVerifyRequest request) {
    return guardApi(() => _api.verifyRegistration(request));
  }

  Future<LoginStartResponse> login(PhoneAuthRequest request) {
    return guardApi(() => _api.login(request));
  }

  Future<LoginVerifyResponse> verifyLogin(OtpVerifyRequest request) {
    return guardApi(() => _api.verifyLogin(request));
  }

  Future<UserProfile> me() => guardApi(_api.me);

  Future<TokenPairResponse> refresh(RefreshTokenRequest request) {
    return guardApi(() => _api.refresh(request));
  }

  Future<MessageResponse> logout(RefreshTokenRequest request) {
    return guardApi(() => _api.logout(request));
  }

  Future<EmailStatusResponse> bindEmail(EmailBindRequest request) {
    return guardApi(() => _api.bindEmail(request));
  }

  Future<EmailStatusResponse> verifyEmail(EmailVerifyRequest request) {
    return guardApi(() => _api.verifyEmail(request));
  }

  Future<EmailStatusResponse> resendEmailCode() =>
      guardApi(_api.resendEmailCode);

  Future<MessageResponse> health() => guardApi(_api.health);

  Future<List<AuthCountry>> countries() => guardApi(_api.countries);
}
