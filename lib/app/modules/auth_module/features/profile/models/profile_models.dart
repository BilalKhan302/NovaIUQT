import 'package:iuqt/app/core/utils/json_parse.dart';

class UpdateProfileRequest {
  const UpdateProfileRequest({
    this.username,
    this.displayName,
    this.profileImage,
    this.gender,
    this.address,
    this.includeProfileImage = false,
    this.includeGender = false,
    this.includeAddress = false,
  });

  final String? username;
  final String? displayName;
  final String? profileImage;
  final String? gender;
  final String? address;
  final bool includeProfileImage;
  final bool includeGender;
  final bool includeAddress;

  Map<String, dynamic> toJson() => {
    if (username != null) 'username': username,
    if (displayName != null) 'display_name': displayName,
    if (includeProfileImage) 'profile_image': profileImage ?? '',
    if (includeGender) 'gender': gender ?? '',
    if (includeAddress) 'address': address ?? '',
  };
}

class UsernameCheckResponse {
  const UsernameCheckResponse({
    required this.username,
    required this.available,
    required this.isOwn,
    this.message,
  });

  final String username;
  final bool available;
  final bool isOwn;
  final String? message;

  factory UsernameCheckResponse.fromJson(Map<String, dynamic> json) {
    return UsernameCheckResponse(
      username: jsonString(json['username']) ?? '',
      available: jsonBool(json['available']) ?? false,
      isOwn: jsonBool(json['is_own']) ?? false,
      message: jsonString(json['message']),
    );
  }

  Map<String, dynamic> toJson() => {
    'username': username,
    'available': available,
    'is_own': isOwn,
    'message': message,
  };
}
