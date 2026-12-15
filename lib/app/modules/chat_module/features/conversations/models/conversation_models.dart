import 'package:iuqt/app/core/utils/json_parse.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/chat_feature_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';

class ConversationParticipant {
  const ConversationParticipant({
    required this.userId,
    this.username,
    this.displayName,
    this.profileImage,
    this.nickname,
    this.online,
    this.lastSeenAt,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final String? nickname;
  final bool? online;
  final DateTime? lastSeenAt;

  String get label {
    if (nickname != null && nickname!.isNotEmpty) return nickname!;
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    return username ?? userId;
  }

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    return ConversationParticipant(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      nickname: jsonString(json['nickname']),
      online: jsonBool(json['online']),
      lastSeenAt: jsonDate(json['last_seen_at']),
    );
  }

  ConversationParticipant copyWith({
    String? username,
    String? displayName,
    String? profileImage,
    String? nickname,
    bool? online,
    DateTime? lastSeenAt,
    bool clearLastSeen = false,
    bool clearNickname = false,
    bool clearImage = false,
  }) {
    return ConversationParticipant(
      userId: userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      profileImage: clearImage ? null : (profileImage ?? this.profileImage),
      nickname: clearNickname ? null : (nickname ?? this.nickname),
      online: online ?? this.online,
      lastSeenAt: clearLastSeen ? null : (lastSeenAt ?? this.lastSeenAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'nickname': nickname,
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
    this.edited = false,
    this.deleted = false,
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
  final bool edited;
  final bool deleted;

  LastMessagePreview copyWith({
    String? status,
    String? content,
    bool? edited,
    bool? deleted,
    bool clearContent = false,
    MessageSender? sender,
  }) {
    return LastMessagePreview(
      messageId: messageId,
      content: clearContent ? '' : (content ?? this.content),
      messageType: messageType,
      senderId: senderId,
      sender: sender ?? this.sender,
      createdAt: createdAt,
      mediaId: mediaId,
      durationSeconds: durationSeconds,
      status: status ?? this.status,
      edited: edited ?? this.edited,
      deleted: deleted ?? this.deleted,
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
      edited: jsonBool(json['edited']) ?? false,
      deleted: jsonBool(json['deleted']) ?? false,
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
    'edited': edited,
    'deleted': deleted,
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
    this.pinned = false,
    this.archived = false,
    this.localClearedAt,
    this.localPinnedMessageId,
    this.localPinnedPreview,
    this.localHiddenMessageIds = const [],
    this.carriesLocalFlags = false,
    this.serverPins = const [],
    this.carriesServerPins = false,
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
  final bool pinned;
  final bool archived;
  final DateTime? localClearedAt;
  final String? localPinnedMessageId;
  final String? localPinnedPreview;
  final List<String> localHiddenMessageIds;
  final bool carriesLocalFlags;
  final List<PinnedMessage> serverPins;
  final bool carriesServerPins;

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
      pinned: jsonBool(json['pinned']) ?? false,
      archived: jsonBool(json['archived']) ?? false,
      localClearedAt: jsonDate(json['local_cleared_at']),
      localPinnedMessageId: jsonString(json['local_pinned_message_id']),
      localPinnedPreview: jsonString(json['local_pinned_preview']),
      localHiddenMessageIds: jsonStringList(json['local_hidden_message_ids']),
      carriesLocalFlags:
          json.containsKey('local_cleared_at') ||
          json.containsKey('local_pinned_message_id') ||
          json.containsKey('local_hidden_message_ids'),
      serverPins: readPinnedMessages(json['server_pins']),
      carriesServerPins: json.containsKey('server_pins'),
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
    bool? pinned,
    bool? archived,
    bool clearLastMessage = false,
    DateTime? localClearedAt,
    String? localPinnedMessageId,
    String? localPinnedPreview,
    List<String>? localHiddenMessageIds,
    bool? carriesLocalFlags,
    bool clearLocalPin = false,
    List<PinnedMessage>? serverPins,
    bool? carriesServerPins,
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
      pinned: pinned ?? this.pinned,
      archived: archived ?? this.archived,
      localClearedAt: localClearedAt ?? this.localClearedAt,
      localPinnedMessageId: clearLocalPin
          ? null
          : (localPinnedMessageId ?? this.localPinnedMessageId),
      localPinnedPreview: clearLocalPin
          ? null
          : (localPinnedPreview ?? this.localPinnedPreview),
      localHiddenMessageIds: localHiddenMessageIds ?? this.localHiddenMessageIds,
      carriesLocalFlags: carriesLocalFlags ?? this.carriesLocalFlags,
      serverPins: serverPins ?? this.serverPins,
      carriesServerPins: carriesServerPins ?? this.carriesServerPins,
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
    'pinned': pinned,
    'archived': archived,
    'local_cleared_at': localClearedAt?.toUtc().toIso8601String(),
    'local_pinned_message_id': localPinnedMessageId,
    'local_pinned_preview': localPinnedPreview,
    'local_hidden_message_ids': localHiddenMessageIds,
    if (carriesServerPins)
      'server_pins': serverPins.map((item) => item.toJson()).toList(),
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
