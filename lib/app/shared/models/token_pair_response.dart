import '../../core/utils/json_parse.dart';

class TokenPairResponse {
  const TokenPairResponse({
    required this.accessToken,
    required this.refreshToken,
    this.message,
    this.accessTokenExpiresAt,
    this.refreshTokenExpiresAt,
    this.sessionId,
  });

  final String? message;
  final String accessToken;
  final String refreshToken;
  final DateTime? accessTokenExpiresAt;
  final DateTime? refreshTokenExpiresAt;
  final String? sessionId;

  factory TokenPairResponse.fromJson(Map<String, dynamic> json) {
    final access = jsonString(json['access_token']);
    final refresh = jsonString(json['refresh_token']);
    if (access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty) {
      throw const FormatException('Token response is missing tokens');
    }
    return TokenPairResponse(
      message: jsonString(json['message']),
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: jsonDate(json['access_token_expires_at']),
      refreshTokenExpiresAt: jsonDate(json['refresh_token_expires_at']),
      sessionId: jsonString(json['session_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'message': message,
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'access_token_expires_at': accessTokenExpiresAt?.toUtc().toIso8601String(),
    'refresh_token_expires_at': refreshTokenExpiresAt
        ?.toUtc()
        .toIso8601String(),
  };
}
