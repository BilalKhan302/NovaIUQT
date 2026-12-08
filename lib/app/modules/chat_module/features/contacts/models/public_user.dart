import 'package:iuqt/app/core/utils/json_parse.dart';

class PublicUser {
  const PublicUser({
    required this.id,
    this.username,
    this.displayName,
    this.profileImage,
  });

  final String id;
  final String? username;
  final String? displayName;
  final String? profileImage;

  String get label => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (username ?? id);

  factory PublicUser.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('User search result is missing id');
    }
    return PublicUser(
      id: id,
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
  };
}
