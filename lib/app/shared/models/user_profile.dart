import '../../core/utils/json_parse.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    this.phoneNumber,
    this.countryCode,
    this.homeCountry,
    this.homeRegion,
    this.email,
    this.emailVerified,
    this.username,
    this.displayName,
    this.profileImage,
    this.gender,
    this.address,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? phoneNumber;
  final String? countryCode;
  final String? homeCountry;
  final String? homeRegion;
  final String? email;
  final bool? emailVerified;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final String? gender;
  final String? address;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasIdentity =>
      username != null &&
      username!.isNotEmpty &&
      displayName != null &&
      displayName!.isNotEmpty;

  String get label {
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    if (username != null && username!.isNotEmpty) return username!;
    return phoneNumber ?? id;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('User profile is missing id');
    }
    return UserProfile(
      id: id,
      phoneNumber: jsonString(json['phone_number']),
      countryCode: jsonString(json['country_code']),
      homeCountry: jsonString(json['home_country']),
      homeRegion: jsonString(json['home_region']),
      email: jsonString(json['email']),
      emailVerified: jsonBool(json['email_verified']),
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      gender: jsonString(json['gender']),
      address: jsonString(json['address']),
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'phone_number': phoneNumber,
    'country_code': countryCode,
    'home_country': homeCountry,
    'home_region': homeRegion,
    'email': email,
    'email_verified': emailVerified,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'gender': gender,
    'address': address,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
  };
}
