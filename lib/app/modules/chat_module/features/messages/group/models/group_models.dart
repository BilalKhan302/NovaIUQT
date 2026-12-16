import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/utils/json_parse.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';

class GroupMember {
  const GroupMember({
    required this.userId,
    required this.role,
    this.joinedAt,
    this.username,
    this.displayName,
    this.nickname,
    this.profileImage,
    this.online = false,
    this.lastSeenAt,
  });

  final String userId;
  final String role;
  final DateTime? joinedAt;
  final String? username;
  final String? displayName;
  final String? nickname;
  final String? profileImage;
  final bool online;
  final DateTime? lastSeenAt;

  bool get hasName {
    if (displayName != null && displayName!.isNotEmpty) return true;
    return username != null && username!.isNotEmpty;
  }

  String get label {
    if (nickname != null && nickname!.isNotEmpty) return nickname!;
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    if (username != null && username!.isNotEmpty) return username!;
    return userId;
  }

  GroupMember withUpdated({
    String? displayName,
    String? username,
    String? profileImage,
  }) {
    final image = profileImage?.trim();
    return GroupMember(
      userId: userId,
      role: role,
      joinedAt: joinedAt,
      username: (username != null && username.isNotEmpty) ? username : this.username,
      displayName: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : this.displayName,
      nickname: nickname,
      profileImage: image == null
          ? this.profileImage
          : (image.isEmpty ? null : image),
      online: online,
      lastSeenAt: lastSeenAt,
    );
  }

  GroupMember withProfile(GroupMember? previous) {
    if (previous == null) return this;
    return GroupMember(
      userId: userId,
      role: role,
      joinedAt: joinedAt ?? previous.joinedAt,
      username: _kept(username, previous.username),
      displayName: _kept(displayName, previous.displayName),
      nickname: (nickname != null && nickname!.isNotEmpty) ? nickname : null,
      profileImage: _kept(profileImage, previous.profileImage),
      online: online || previous.online,
      lastSeenAt: lastSeenAt ?? previous.lastSeenAt,
    );
  }

  String get imageUrl {
    final path = profileImage;
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
    return path;
  }

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    final user = jsonMap(json['user']) ?? jsonMap(json['profile']);
    String? field(String key) =>
        jsonString(json[key]) ?? (user == null ? null : jsonString(user[key]));
    return GroupMember(
      userId: field('user_id') ?? jsonString(user?['id']) ?? '',
      role: jsonString(json['role']) ?? 'member',
      joinedAt: jsonDate(json['joined_at']),
      username: field('username'),
      displayName: field('display_name'),
      nickname: field('nickname') ?? field('alias'),
      profileImage: field('profile_image'),
      online: jsonBool(json['online']) ?? jsonBool(user?['online']) ?? false,
      lastSeenAt: jsonDate(json['last_seen_at']) ?? jsonDate(user?['last_seen_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'role': role,
    'joined_at': joinedAt?.toUtc().toIso8601String(),
    'username': username,
    'display_name': displayName,
    'nickname': nickname,
    'profile_image': profileImage,
    'online': online,
    'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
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

  bool get membersNamed =>
      members.isNotEmpty && members.every((item) => item.hasName);

  GroupResponse mergeProfiles(GroupResponse? previous) {
    if (previous == null) return this;
    final incoming = members.isEmpty ? previous.members : members;
    final prior = {for (final item in previous.members) item.userId: item};
    return GroupResponse(
      id: id,
      type: type,
      name: name.isEmpty ? previous.name : name,
      description: description ?? previous.description,
      imageMediaId: imageMediaId ?? previous.imageMediaId,
      imageUrl: imageUrl ?? previous.imageUrl,
      createdBy: createdBy ?? previous.createdBy,
      members: [
        for (final item in incoming) item.withProfile(prior[item.userId]),
      ],
      participants: participants.isEmpty ? previous.participants : participants,
      myRole: myRole ?? previous.myRole,
      canMessage: canMessage,
      active: active,
      createdAt: createdAt ?? previous.createdAt,
      updatedAt: updatedAt ?? previous.updatedAt,
      created: created,
    );
  }

  GroupResponse replaceMembers(
    List<GroupMember> next, {
    List<String>? participants,
  }) {
    return GroupResponse(
      id: id,
      type: type,
      name: name,
      description: description,
      imageMediaId: imageMediaId,
      imageUrl: imageUrl,
      createdBy: createdBy,
      members: next,
      participants: participants ?? this.participants,
      myRole: myRole,
      canMessage: canMessage,
      active: active,
      createdAt: createdAt,
      updatedAt: updatedAt,
      created: created,
    );
  }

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

String? _kept(String? next, String? previous) {
  if (next != null && next.isNotEmpty) return next;
  if (previous != null && previous.isNotEmpty) return previous;
  return next;
}

/// Name this member should show inside the group.
///
/// An empty nickname is a clear, so the previous alias is not kept.
MessageSender senderFromMember(GroupMember member, [MessageSender? current]) {
  final base = current ?? MessageSender(userId: member.userId);
  final nick = member.nickname;
  final cleared = nick == null || nick.isEmpty;
  final shown = member.label == member.userId ? null : member.label;
  return base.copyWith(
    username: member.username,
    displayName: shown,
    nickname: cleared ? null : nick,
    clearNickname: cleared,
    profileImage: member.profileImage,
  );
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
