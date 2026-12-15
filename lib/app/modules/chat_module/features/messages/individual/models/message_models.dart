import 'package:iuqt/app/core/utils/json_parse.dart';

class MessageSender {
  const MessageSender({
    required this.userId,
    this.username,
    this.displayName,
    this.nickname,
    this.profileImage,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? nickname;
  final String? profileImage;

  String get label {
    if (nickname != null && nickname!.isNotEmpty) return nickname!;
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    return username ?? userId;
  }

  MessageSender copyWith({
    String? username,
    String? displayName,
    String? nickname,
    String? profileImage,
    bool clearNickname = false,
  }) {
    return MessageSender(
      userId: userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      nickname: clearNickname ? null : (nickname ?? this.nickname),
      profileImage: profileImage ?? this.profileImage,
    );
  }

  factory MessageSender.fromJson(Map<String, dynamic> json) {
    return MessageSender(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      nickname: jsonString(json['nickname']) ?? jsonString(json['alias']),
      profileImage: jsonString(json['profile_image']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'display_name': displayName,
    'nickname': nickname,
    'profile_image': profileImage,
  };
}

class SharedContact {
  const SharedContact({
    required this.userId,
    this.username,
    this.displayName,
    this.profileImage,
    this.isFriend = false,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final bool isFriend;

  String get label {
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    if (username != null && username!.isNotEmpty) return username!;
    return userId;
  }

  factory SharedContact.fromJson(Map<String, dynamic> json) {
    return SharedContact(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      isFriend: jsonBool(json['is_friend']) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'is_friend': isFriend,
  };
}

SharedContact? readSharedContact(Map<String, dynamic> json) {
  final raw = jsonMap(json['shared_contact']);
  if (raw == null) return null;
  final contact = SharedContact.fromJson(raw);
  if (contact.userId.isEmpty) return null;
  return contact;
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
    this.replyToId,
    this.replyPreview,
    this.replyType,
    this.replyDeleted = false,
    this.edited = false,
    this.editedAt,
    this.deleted = false,
    this.forwarded = false,
    this.forwardedManyTimes = false,
    this.sharedContact,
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
  final String? replyToId;
  final String? replyPreview;
  final String? replyType;
  final bool replyDeleted;
  final bool edited;
  final DateTime? editedAt;
  final bool deleted;
  final bool forwarded;
  final bool forwardedManyTimes;
  final SharedContact? sharedContact;

  factory HistoryMessage.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
    final reply = readReply(json);
    return HistoryMessage(
      messageId: jsonString(json['message_id']) ?? jsonString(json['id']) ?? '',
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
      replyToId: reply.id,
      replyPreview: reply.preview,
      replyType: reply.type,
      replyDeleted: reply.deleted,
      edited: jsonBool(json['edited']) ?? false,
      editedAt: jsonDate(json['edited_at']),
      deleted: jsonBool(json['deleted']) ?? false,
      forwarded: jsonBool(json['forwarded']) ?? false,
      forwardedManyTimes: jsonBool(json['forwarded_many_times']) ?? false,
      sharedContact: readSharedContact(json),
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
    'reply_to_message_id': replyToId,
    'reply_to_id': replyToId,
    'reply_preview': replyPreview,
    'reply_type': replyType,
    'reply_deleted': replyDeleted,
    'edited': edited,
    'edited_at': editedAt?.toUtc().toIso8601String(),
    'deleted': deleted,
    'forwarded': forwarded,
    'forwarded_many_times': forwardedManyTimes,
    'shared_contact': sharedContact?.toJson(),
  };
}

/// Quote fields from a history row, a send response, or a row saved on this phone.
class ReplySnapshot {
  const ReplySnapshot({this.id, this.preview, this.type, this.deleted = false});

  final String? id;
  final String? preview;
  final String? type;
  final bool deleted;
}

ReplySnapshot readReply(Map<String, dynamic> json) {
  final quote = jsonMap(json['reply_to']);
  final id =
      jsonString(json['reply_to_message_id']) ??
      jsonString(json['reply_to_id']) ??
      (quote == null ? null : jsonString(quote['message_id']));
  final deleted =
      jsonBool(quote?['deleted']) ?? jsonBool(json['reply_deleted']) ?? false;
  return ReplySnapshot(
    id: id,
    preview: deleted
        ? null
        : (jsonString(quote?['content']) ?? jsonString(json['reply_preview'])),
    type: jsonString(quote?['message_type']) ?? jsonString(json['reply_type']),
    deleted: deleted,
  );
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
    this.pinnedRaw,
  });

  final List<HistoryMessage> items;
  final int limit;
  final String? nextCursor;
  final bool hasMore;
  final bool canMessage;
  final bool? online;
  final DateTime? lastSeenAt;
  final List<Map<String, dynamic>>? pinnedRaw;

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
      pinnedRaw: json.containsKey('pinned_messages')
          ? jsonMapList(json['pinned_messages'])
          : null,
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
  const SendTextRequest({required this.content, this.replyToMessageId});

  final String content;
  final String? replyToMessageId;

  Map<String, dynamic> toJson() => {
    'content': content,
    if (replyToMessageId != null && replyToMessageId!.isNotEmpty)
      'reply_to_message_id': replyToMessageId,
  };
}

class SendMediaMessageRequest {
  const SendMediaMessageRequest({
    required this.mediaId,
    required this.type,
    this.durationSeconds,
    this.replyToMessageId,
  });

  final String mediaId;
  final String type;
  final int? durationSeconds;
  final String? replyToMessageId;

  Map<String, dynamic> toJson() => {
    'media_id': mediaId,
    'type': type,
    if (durationSeconds != null) 'duration_seconds': durationSeconds,
    if (replyToMessageId != null && replyToMessageId!.isNotEmpty)
      'reply_to_message_id': replyToMessageId,
  };
}

class MessageDeleteResult {
  const MessageDeleteResult({
    required this.conversationId,
    required this.messageIds,
    required this.forEveryone,
    this.deletedAt,
    this.userId,
  });

  final String conversationId;
  final List<String> messageIds;
  final bool forEveryone;
  final DateTime? deletedAt;
  final String? userId;

  factory MessageDeleteResult.fromJson(Map<String, dynamic> json) {
    return MessageDeleteResult(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageIds: jsonStringList(json['message_ids']),
      forEveryone: jsonBool(json['for_everyone']) ?? false,
      deletedAt: jsonDate(json['deleted_at']),
      userId: jsonString(json['user_id']),
    );
  }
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
    this.replyToId,
    this.replyPreview,
    this.replyType,
    this.replyDeleted = false,
    this.edited = false,
    this.editedAt,
    this.deleted = false,
    this.forwarded = false,
    this.forwardedManyTimes = false,
    this.sharedContact,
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
  final String? replyToId;
  final String? replyPreview;
  final String? replyType;
  final bool replyDeleted;
  final bool edited;
  final DateTime? editedAt;
  final bool deleted;
  final bool forwarded;
  final bool forwardedManyTimes;
  final SharedContact? sharedContact;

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
      replyToId: replyToId,
      replyPreview: replyPreview,
      replyType: replyType,
      replyDeleted: replyDeleted,
      edited: edited,
      editedAt: editedAt,
      deleted: deleted,
      forwarded: forwarded,
      forwardedManyTimes: forwardedManyTimes,
      sharedContact: sharedContact,
    );
  }

  factory SentMessage.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']) ?? jsonString(json['message_id']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Message is missing id');
    }
    final sender = jsonMap(json['sender']);
    final reply = readReply(json);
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
      replyToId: reply.id,
      replyPreview: reply.preview,
      replyType: reply.type,
      replyDeleted: reply.deleted,
      edited: jsonBool(json['edited']) ?? false,
      editedAt: jsonDate(json['edited_at']),
      deleted: jsonBool(json['deleted']) ?? false,
      forwarded: jsonBool(json['forwarded']) ?? false,
      forwardedManyTimes: jsonBool(json['forwarded_many_times']) ?? false,
      sharedContact: readSharedContact(json),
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
    'reply_to_message_id': replyToId,
    'reply_preview': replyPreview,
    'reply_type': replyType,
    'reply_deleted': replyDeleted,
    'edited': edited,
    'edited_at': editedAt?.toUtc().toIso8601String(),
    'deleted': deleted,
    'forwarded': forwarded,
    'forwarded_many_times': forwardedManyTimes,
    'shared_contact': sharedContact?.toJson(),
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
