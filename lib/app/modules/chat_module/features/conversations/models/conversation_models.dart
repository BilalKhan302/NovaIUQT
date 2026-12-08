import 'package:iuqt/app/core/utils/json_parse.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';

class ConversationParticipant {
  const ConversationParticipant({
    required this.userId,
    this.username,
    this.displayName,
    this.profileImage,
    this.online,
    this.lastSeenAt,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final bool? online;
  final DateTime? lastSeenAt;

  String get label => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (username ?? userId);

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    return ConversationParticipant(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      online: jsonBool(json['online']),
      lastSeenAt: jsonDate(json['last_seen_at']),
    );
  }

  ConversationParticipant copyWith({
    bool? online,
    DateTime? lastSeenAt,
    bool clearLastSeen = false,
  }) {
    return ConversationParticipant(
      userId: userId,
      username: username,
      displayName: displayName,
      profileImage: profileImage,
      online: online ?? this.online,
      lastSeenAt: clearLastSeen ? null : (lastSeenAt ?? this.lastSeenAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'online': online,
    'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
  };
}

class LastMessagePreview {
  const LastMessagePreview({
    required this.messageId,
    required this.messageType,
    required this.senderId,
    this.content,
    this.sender,
    this.createdAt,
    this.mediaId,
    this.durationSeconds,
    this.status,
  });

  final String messageId;
  final String? content;
  final String messageType;
  final String senderId;
  final MessageSender? sender;
  final DateTime? createdAt;
  final String? mediaId;
  final int? durationSeconds;
  final String? status;

  LastMessagePreview copyWith({String? status}) {
    return LastMessagePreview(
      messageId: messageId,
      content: content,
      messageType: messageType,
      senderId: senderId,
      sender: sender,
      createdAt: createdAt,
      mediaId: mediaId,
      durationSeconds: durationSeconds,
      status: status ?? this.status,
    );
  }

  factory LastMessagePreview.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
    return LastMessagePreview(
      messageId: jsonString(json['message_id']) ?? '',
      content: jsonString(json['content']),
      messageType: jsonString(json['message_type']) ?? 'text',
      senderId: jsonString(json['sender_id']) ?? '',
      sender: sender == null ? null : MessageSender.fromJson(sender),
      createdAt: jsonDate(json['created_at']),
      mediaId: jsonString(json['media_id']),
      durationSeconds: jsonInt(json['duration_seconds']),
      status: jsonString(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'message_id': messageId,
    'content': content,
    'message_type': messageType,
    'sender_id': senderId,
    'sender': sender?.toJson(),
    'created_at': createdAt?.toUtc().toIso8601String(),
    'media_id': mediaId,
    'duration_seconds': durationSeconds,
    if (status != null) 'status': status,
  };
}

class ConversationSummary {
  const ConversationSummary({
    required this.conversationId,
    required this.type,
    required this.unreadCount,
    required this.canMessage,
    this.participant,
    this.lastMessage,
    this.name,
    this.description,
    this.imageMediaId,
    this.imageUrl,
    this.membersCount,
    this.myRole,
  });

  final String conversationId;
  final String type;
  final ConversationParticipant? participant;
  final LastMessagePreview? lastMessage;
  final int unreadCount;
  final bool canMessage;
  final String? name;
  final String? description;
  final String? imageMediaId;
  final String? imageUrl;
  final int? membersCount;
  final String? myRole;

  bool get isGroup => type == 'group';

  String get title {
    if (isGroup && name != null && name!.isNotEmpty) return name!;
    return participant?.label ?? conversationId;
  }

  factory ConversationSummary.fromJson(Map<String, dynamic> json) {
    final participant = jsonMap(json['participant']);
    final last = jsonMap(json['last_message']);
    return ConversationSummary(
      conversationId: jsonString(json['conversation_id']) ?? '',
      type: jsonString(json['type']) ?? 'private',
      participant: participant == null
          ? null
          : ConversationParticipant.fromJson(participant),
      lastMessage: last == null ? null : LastMessagePreview.fromJson(last),
      unreadCount: jsonInt(json['unread_count']) ?? 0,
      canMessage: jsonBool(json['can_message']) ?? false,
      name: jsonString(json['name']),
      description: jsonString(json['description']),
      imageMediaId: jsonString(json['image_media_id']),
      imageUrl: jsonString(json['image_url']),
      membersCount: jsonInt(json['members_count']),
      myRole: jsonString(json['my_role']),
    );
  }

  ConversationSummary copyWith({
    ConversationParticipant? participant,
    LastMessagePreview? lastMessage,
    int? unreadCount,
    bool? canMessage,
    String? name,
    String? description,
    String? imageMediaId,
    String? imageUrl,
    int? membersCount,
    String? myRole,
    bool clearLastMessage = false,
  }) {
    return ConversationSummary(
      conversationId: conversationId,
      type: type,
      participant: participant ?? this.participant,
      lastMessage: clearLastMessage ? null : (lastMessage ?? this.lastMessage),
      unreadCount: unreadCount ?? this.unreadCount,
      canMessage: canMessage ?? this.canMessage,
      name: name ?? this.name,
      description: description ?? this.description,
      imageMediaId: imageMediaId ?? this.imageMediaId,
      imageUrl: imageUrl ?? this.imageUrl,
      membersCount: membersCount ?? this.membersCount,
      myRole: myRole ?? this.myRole,
    );
  }

  Map<String, dynamic> toJson() => {
    'conversation_id': conversationId,
    'type': type,
    'participant': participant?.toJson(),
    'last_message': lastMessage?.toJson(),
    'unread_count': unreadCount,
    'can_message': canMessage,
    'name': name,
    'description': description,
    'image_media_id': imageMediaId,
    'image_url': imageUrl,
    'members_count': membersCount,
    'my_role': myRole,
  };
}

class ConversationPage {
  const ConversationPage({
    required this.items,
    required this.limit,
    required this.offset,
    required this.total,
  });

  final List<ConversationSummary> items;
  final int limit;
  final int offset;
  final int total;

  factory ConversationPage.fromJson(Map<String, dynamic> json) {
    return ConversationPage(
      items: [
        for (final item in jsonMapList(json['items']))
          ConversationSummary.fromJson(item),
      ],
      limit: jsonInt(json['limit']) ?? 20,
      offset: jsonInt(json['offset']) ?? 0,
      total: jsonInt(json['total']) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
    'limit': limit,
    'offset': offset,
    'total': total,
  };
}

class CreateConversationRequest {
  const CreateConversationRequest({required this.receiverId});

  final String receiverId;

  Map<String, dynamic> toJson() => {'receiver_id': receiverId};
}

class ConversationCreated {
  const ConversationCreated({
    required this.id,
    required this.type,
    required this.participants,
    required this.created,
    required this.canMessage,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String type;
  final List<String> participants;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool created;
  final bool canMessage;

  factory ConversationCreated.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Conversation response is missing id');
    }
    return ConversationCreated(
      id: id,
      type: jsonString(json['type']) ?? 'private',
      participants: jsonStringList(json['participants']),
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
      created: jsonBool(json['created']) ?? false,
      canMessage: jsonBool(json['can_message']) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'participants': participants,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
    'created': created,
    'can_message': canMessage,
  };
}
