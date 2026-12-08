import 'package:iuqt/app/core/utils/json_parse.dart';

class GroupMember {
  const GroupMember({
    required this.userId,
    required this.role,
    this.joinedAt,
  });

  final String userId;
  final String role;
  final DateTime? joinedAt;

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      userId: jsonString(json['user_id']) ?? '',
      role: jsonString(json['role']) ?? 'member',
      joinedAt: jsonDate(json['joined_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'role': role,
    'joined_at': joinedAt?.toUtc().toIso8601String(),
  };
}

class GroupResponse {
  const GroupResponse({
    required this.id,
    required this.type,
    required this.name,
    required this.members,
    required this.participants,
    required this.canMessage,
    required this.active,
    required this.created,
    this.description,
    this.imageMediaId,
    this.imageUrl,
    this.createdBy,
    this.myRole,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String type;
  final String name;
  final String? description;
  final String? imageMediaId;
  final String? imageUrl;
  final String? createdBy;
  final List<GroupMember> members;
  final List<String> participants;
  final String? myRole;
  final bool canMessage;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool created;

  bool get isAdmin => myRole == 'admin';

  factory GroupResponse.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']) ?? jsonString(json['conversation_id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Group response is missing id');
    }
    return GroupResponse(
      id: id,
      type: jsonString(json['type']) ?? 'group',
      name: jsonString(json['name']) ?? '',
      description: jsonString(json['description']),
      imageMediaId: jsonString(json['image_media_id']),
      imageUrl: jsonString(json['image_url']),
      createdBy: jsonString(json['created_by']),
      members: [
        for (final item in jsonMapList(json['members']))
          GroupMember.fromJson(item),
      ],
      participants: jsonStringList(json['participants']),
      myRole: jsonString(json['my_role']),
      canMessage: jsonBool(json['can_message']) ?? false,
      active: jsonBool(json['active']) ?? true,
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
      created: jsonBool(json['created']) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'name': name,
    'description': description,
    'image_media_id': imageMediaId,
    'image_url': imageUrl,
    'created_by': createdBy,
    'members': members.map((item) => item.toJson()).toList(),
    'participants': participants,
    'my_role': myRole,
    'can_message': canMessage,
    'active': active,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
    'created': created,
  };
}

class CreateGroupRequest {
  const CreateGroupRequest({
    required this.name,
    required this.memberIds,
    this.description,
    this.imageMediaId,
  });

  final String name;
  final String? description;
  final String? imageMediaId;
  final List<String> memberIds;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (description != null) 'description': description,
    if (imageMediaId != null && imageMediaId!.isNotEmpty)
      'image_media_id': imageMediaId,
    'member_ids': memberIds,
  };
}

class UpdateGroupRequest {
  const UpdateGroupRequest({
    this.name,
    this.description,
    this.imageMediaId,
    this.clearImage = false,
  });

  final String? name;
  final String? description;
  final String? imageMediaId;
  final bool clearImage;

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (description != null) 'description': description,
    if (clearImage) 'clear_image': true,
    if (!clearImage && imageMediaId != null) 'image_media_id': imageMediaId,
  };
}

class AddMembersRequest {
  const AddMembersRequest({required this.memberIds});

  final List<String> memberIds;

  Map<String, dynamic> toJson() => {'member_ids': memberIds};
}

class SetMemberRoleRequest {
  const SetMemberRoleRequest({required this.role});

  final String role;

  Map<String, dynamic> toJson() => {'role': role};
}
