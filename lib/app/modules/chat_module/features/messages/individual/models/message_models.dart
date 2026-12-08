import 'package:iuqt/app/core/utils/json_parse.dart';

class MessageSender {
  const MessageSender({
    required this.userId,
    this.username,
    this.displayName,
    this.profileImage,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? profileImage;

  String get label => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (username ?? userId);

  factory MessageSender.fromJson(Map<String, dynamic> json) {
    return MessageSender(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
  };
}

class HistoryMessage {
  const HistoryMessage({
    required this.messageId,
    required this.conversationId,
    required this.senderId,
    required this.messageType,
    required this.status,
    this.receiverId,
    this.sender,
    this.content,
    this.createdAt,
    this.cursor,
    this.mediaId,
    this.url,
    this.durationSeconds,
    this.localPath,
  });

  final String messageId;
  final String conversationId;
  final String senderId;
  final String? receiverId;
  final MessageSender? sender;
  final String messageType;
  final String? content;
  final String status;
  final DateTime? createdAt;
  final String? cursor;
  final String? mediaId;
  final String? url;
  final int? durationSeconds;
  final String? localPath;

  factory HistoryMessage.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
    return HistoryMessage(
      messageId: jsonString(json['message_id']) ?? '',
      conversationId: jsonString(json['conversation_id']) ?? '',
      senderId: jsonString(json['sender_id']) ?? '',
      receiverId: jsonString(json['receiver_id']),
      sender: sender == null ? null : MessageSender.fromJson(sender),
      messageType: jsonString(json['message_type']) ?? 'text',
      content: jsonString(json['content']),
      status: jsonString(json['status']) ?? 'sent',
      createdAt: jsonDate(json['created_at']),
      cursor: jsonString(json['cursor']),
      mediaId: jsonString(json['media_id']),
      url: jsonString(json['url']),
      durationSeconds: jsonInt(json['duration_seconds']),
      localPath: jsonString(json['local_path']),
    );
  }

  Map<String, dynamic> toJson() => {
    'message_id': messageId,
    'conversation_id': conversationId,
    'sender_id': senderId,
    'sender': sender?.toJson(),
    if (receiverId != null) 'receiver_id': receiverId,
    'message_type': messageType,
    'content': content,
    'status': status,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'cursor': cursor,
    'media_id': mediaId,
    'url': url,
    'duration_seconds': durationSeconds,
    'local_path': localPath,
  };
}

class MessageHistoryPage {
  const MessageHistoryPage({
    required this.items,
    required this.limit,
    required this.hasMore,
    required this.canMessage,
    this.nextCursor,
    this.online,
    this.lastSeenAt,
  });

  final List<HistoryMessage> items;
  final int limit;
  final String? nextCursor;
  final bool hasMore;
  final bool canMessage;
  final bool? online;
  final DateTime? lastSeenAt;

  factory MessageHistoryPage.fromJson(Map<String, dynamic> json) {
    return MessageHistoryPage(
      items: [
        for (final item in jsonMapList(json['items']))
          HistoryMessage.fromJson(item),
      ],
      limit: jsonInt(json['limit']) ?? 20,
      nextCursor: jsonString(json['next_cursor']),
      hasMore: jsonBool(json['has_more']) ?? false,
      canMessage: jsonBool(json['can_message']) ?? false,
      online: jsonBool(json['online']),
      lastSeenAt: jsonDate(json['last_seen_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
    'limit': limit,
    'next_cursor': nextCursor,
    'has_more': hasMore,
    'can_message': canMessage,
    'online': online,
    'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
  };
}

class SendTextRequest {
  const SendTextRequest({required this.content});

  final String content;

  Map<String, dynamic> toJson() => {'content': content};
}

class SendMediaMessageRequest {
  const SendMediaMessageRequest({
    required this.mediaId,
    required this.type,
    this.durationSeconds,
  });

  final String mediaId;
  final String type;
  final int? durationSeconds;

  Map<String, dynamic> toJson() => {
    'media_id': mediaId,
    'type': type,
    if (durationSeconds != null) 'duration_seconds': durationSeconds,
  };
}

class SentMessage {
  const SentMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.messageType,
    required this.status,
    this.receiverId,
    this.sender,
    this.content,
    this.mediaId,
    this.url,
    this.durationSeconds,
    this.createdAt,
    this.updatedAt,
    this.cursor,
    this.unreadCount,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String? receiverId;
  final MessageSender? sender;
  final String messageType;
  final String? content;
  final String? mediaId;
  final String? url;
  final int? durationSeconds;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? cursor;
  final int? unreadCount;

  HistoryMessage toHistory() {
    return HistoryMessage(
      messageId: id,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      sender: sender,
      messageType: messageType,
      content: content,
      status: status,
      createdAt: createdAt,
      cursor: cursor,
      mediaId: mediaId,
      url: url,
      durationSeconds: durationSeconds,
    );
  }

  factory SentMessage.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']) ?? jsonString(json['message_id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Message is missing id');
    }
    final sender = jsonMap(json['sender']);
    return SentMessage(
      id: id,
      conversationId: jsonString(json['conversation_id']) ?? '',
      senderId: jsonString(json['sender_id']) ?? '',
      receiverId: jsonString(json['receiver_id']),
      sender: sender == null ? null : MessageSender.fromJson(sender),
      messageType: jsonString(json['message_type']) ?? 'text',
      content: jsonString(json['content']),
      mediaId: jsonString(json['media_id']),
      url: jsonString(json['url']),
      durationSeconds: jsonInt(json['duration_seconds']),
      status: jsonString(json['status']) ?? 'sent',
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
      cursor: jsonString(json['cursor']),
      unreadCount: jsonInt(json['unread_count']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'sender_id': senderId,
    'sender': sender?.toJson(),
    if (receiverId != null) 'receiver_id': receiverId,
    'message_type': messageType,
    'content': content,
    'media_id': mediaId,
    'url': url,
    'duration_seconds': durationSeconds,
    'status': status,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
    'cursor': cursor,
    'unread_count': unreadCount,
  };
}

class MarkReadRequest {
  const MarkReadRequest({required this.messageIds});

  final List<String> messageIds;

  Map<String, dynamic> toJson() => {'message_ids': messageIds};
}

class MarkReadResponse {
  const MarkReadResponse({
    required this.conversationId,
    required this.messageIds,
    required this.unreadCount,
    this.readAt,
    this.userId,
  });

  final String conversationId;
  final List<String> messageIds;
  final DateTime? readAt;
  final int unreadCount;
  final String? userId;

  factory MarkReadResponse.fromJson(Map<String, dynamic> json) {
    return MarkReadResponse(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageIds: jsonStringList(json['message_ids']),
      readAt: jsonDate(json['read_at']),
      unreadCount: jsonInt(json['unread_count']) ?? 0,
      userId: jsonString(json['user_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'conversation_id': conversationId,
    'message_ids': messageIds,
    'read_at': readAt?.toUtc().toIso8601String(),
    'unread_count': unreadCount,
    'user_id': userId,
  };
}

class UnreadCountResponse {
  const UnreadCountResponse({required this.totalUnread});

  final int totalUnread;

  factory UnreadCountResponse.fromJson(Map<String, dynamic> json) {
    return UnreadCountResponse(totalUnread: jsonInt(json['total_unread']) ?? 0);
  }

  Map<String, dynamic> toJson() => {'total_unread': totalUnread};
}
