import 'package:iuqt/app/core/utils/json_parse.dart';
import 'package:iuqt/app/shared/models/user_profile.dart';

class PhoneAuthRequest {
  const PhoneAuthRequest({required this.phone, required this.countryCode});

  final String phone;
  final String countryCode;

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'country_code': countryCode,
  };
}

class OtpVerifyRequest {
  const OtpVerifyRequest({
    required this.phone,
    required this.countryCode,
    required this.otp,
  });

  final String phone;
  final String countryCode;
  final String otp;

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'country_code': countryCode,
    'otp': otp,
  };
}

class RefreshTokenRequest {
  const RefreshTokenRequest({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => {'refresh_token': refreshToken};
}

class EmailBindRequest {
  const EmailBindRequest({required this.email});

  final String email;

  Map<String, dynamic> toJson() => {'email': email};
}

class EmailVerifyRequest {
  const EmailVerifyRequest({required this.code});

  final String code;

  Map<String, dynamic> toJson() => {'code': code};
}

class RegisterStartResponse {
  const RegisterStartResponse({
    required this.phone,
    required this.countryCode,
    this.homeCountry,
    this.homeRegion,
    this.message,
  });

  final String phone;
  final String countryCode;
  final String? homeCountry;
  final String? homeRegion;
  final String? message;

  factory RegisterStartResponse.fromJson(Map<String, dynamic> json) {
    return RegisterStartResponse(
      phone: jsonString(json['phone']) ?? '',
      countryCode: jsonString(json['country_code']) ?? '',
      homeCountry: jsonString(json['home_country']),
      homeRegion: jsonString(json['home_region']),
      message: jsonString(json['message']),
    );
  }

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'country_code': countryCode,
    'home_country': homeCountry,
    'home_region': homeRegion,
    'message': message,
  };
}

class LoginStartResponse {
  const LoginStartResponse({
    required this.phone,
    required this.countryCode,
    this.message,
  });

  final String phone;
  final String countryCode;
  final String? message;

  factory LoginStartResponse.fromJson(Map<String, dynamic> json) {
    return LoginStartResponse(
      phone: jsonString(json['phone']) ?? '',
      countryCode: jsonString(json['country_code']) ?? '',
      message: jsonString(json['message']),
    );
  }

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'country_code': countryCode,
    'message': message,
  };
}

class RegisterVerifyResponse {
  const RegisterVerifyResponse({required this.user, this.message});

  final String? message;
  final UserProfile user;

  factory RegisterVerifyResponse.fromJson(Map<String, dynamic> json) {
    final user = jsonMap(json['user']);
    if (user == null) {
      throw const FormatException('Registration response is missing user');
    }
    return RegisterVerifyResponse(
      message: jsonString(json['message']),
      user: UserProfile.fromJson(user),
    );
  }

  Map<String, dynamic> toJson() => {'message': message, 'user': user.toJson()};
}

class LoginVerifyResponse {
  const LoginVerifyResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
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
  final UserProfile user;

  factory LoginVerifyResponse.fromJson(Map<String, dynamic> json) {
    final access = jsonString(json['access_token']);
    final refresh = jsonString(json['refresh_token']);
    final user = jsonMap(json['user']);
    if (access == null || refresh == null || user == null) {
      throw const FormatException('Login response is incomplete');
    }
    return LoginVerifyResponse(
      message: jsonString(json['message']),
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: jsonDate(json['access_token_expires_at']),
      refreshTokenExpiresAt: jsonDate(json['refresh_token_expires_at']),
      sessionId: jsonString(json['session_id']),
      user: UserProfile.fromJson(user),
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
    'user': user.toJson(),
  };
}

class EmailStatusResponse {
  const EmailStatusResponse({this.message, this.email, this.emailVerified});

  final String? message;
  final String? email;
  final bool? emailVerified;

  factory EmailStatusResponse.fromJson(Map<String, dynamic> json) {
    return EmailStatusResponse(
      message: jsonString(json['message']),
      email: jsonString(json['email']),
      emailVerified: jsonBool(json['email_verified']),
    );
  }

  Map<String, dynamic> toJson() => {
    'message': message,
    'email': email,
    'email_verified': emailVerified,
  };
}

class MessageResponse {
  const MessageResponse({required this.message});

  final String message;

  factory MessageResponse.fromJson(Map<String, dynamic> json) {
    return MessageResponse(message: jsonString(json['message']) ?? '');
  }

  Map<String, dynamic> toJson() => {'message': message};
}
