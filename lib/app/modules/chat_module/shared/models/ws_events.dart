import 'package:iuqt/app/core/utils/json_parse.dart';

import '../../features/messages/group/models/group_models.dart';
import '../../features/messages/individual/models/chat_feature_models.dart';
import '../../features/messages/individual/models/message_models.dart';

sealed class ServerWsEvent {
  const ServerWsEvent();

  static ServerWsEvent parse(Map<String, dynamic> json) {
    final type = jsonString(json['type']) ?? '';
    final data = jsonMap(json['data']) ?? const <String, dynamic>{};
    switch (type) {
      case 'connection.ready':
        return ConnectionReadyEvent.fromJson(data);
      case 'message.sent':
        return MessageSentEvent(SentMessage.fromJson(data));
      case 'message.new':
        return MessageNewEvent(SentMessage.fromJson(data));
      case 'message.delivered':
        return MessageDeliveredEvent.fromJson(data);
      case 'message.read':
        return MessageReadEvent.fromJson(data);
      case 'message.deleted':
        return MessageDeletedEvent.fromJson(data);
      case 'message.edited':
        return MessageEditedEvent.fromJson(data);
      case 'conversation.deleted':
        return ConversationDeletedEvent.fromJson(data);
      case 'user.profile_updated':
        return UserProfileUpdatedEvent.fromJson(data);
      case 'contact.nickname_updated':
        return ContactNicknameUpdatedEvent.fromJson(data);
      case 'friend.request_received':
      case 'friend.request_accepted':
      case 'friend.request_rejected':
      case 'friend.request_cancelled':
      case 'friend.removed':
      case 'friend.blocked':
      case 'friend.unblocked':
        return FriendLiveEvent(type, data);
      case 'presence.update':
        return PresenceUpdateEvent.fromJson(data);
      case 'group.updated':
      case 'group.member_added':
      case 'group.member_removed':
      case 'group.member_left':
        return _groupEvent(type, data);
      case 'session.replaced':
        return SessionReplacedEvent.fromJson(data);
      case 'message.pinned':
        return MessagePinnedEvent.fromJson(data);
      case 'message.unpinned':
        return MessageUnpinnedEvent.fromJson(data);
      case 'error':
        return WsErrorEvent.fromJson(jsonMap(json['error']) ?? data);
      default:
        return UnknownWsEvent(type, data);
    }
  }
}

class ConnectionReadyEvent extends ServerWsEvent {
  const ConnectionReadyEvent({this.connectionId, this.userId, this.serverTime});

  final String? connectionId;
  final String? userId;
  final DateTime? serverTime;

  factory ConnectionReadyEvent.fromJson(Map<String, dynamic> json) {
    return ConnectionReadyEvent(
      connectionId: jsonString(json['connection_id']),
      userId: jsonString(json['user_id']),
      serverTime: jsonDate(json['server_time']),
    );
  }
}

class MessageSentEvent extends ServerWsEvent {
  const MessageSentEvent(this.message);
  final SentMessage message;
}

class MessageNewEvent extends ServerWsEvent {
  const MessageNewEvent(this.message);
  final SentMessage message;
}

class MessageDeliveredEvent extends ServerWsEvent {
  const MessageDeliveredEvent({
    required this.conversationId,
    required this.messageId,
    this.deliveredAt,
    this.userId,
  });

  final String conversationId;
  final String messageId;
  final DateTime? deliveredAt;
  final String? userId;

  factory MessageDeliveredEvent.fromJson(Map<String, dynamic> json) {
    return MessageDeliveredEvent(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageId: jsonString(json['message_id']) ?? '',
      deliveredAt: jsonDate(json['delivered_at']),
      userId: jsonString(json['user_id']),
    );
  }
}

class MessageReadEvent extends ServerWsEvent {
  const MessageReadEvent({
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

  factory MessageReadEvent.fromJson(Map<String, dynamic> json) {
    return MessageReadEvent(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageIds: jsonStringList(json['message_ids']),
      readAt: jsonDate(json['read_at']),
      unreadCount: jsonInt(json['unread_count']) ?? 0,
      userId: jsonString(json['user_id']),
    );
  }
}

GroupResponse? _groupFrom(Map<String, dynamic> data) {
  final nested = jsonMap(data['group']);
  final source = nested ?? data;
  final id = jsonString(source['id']) ?? jsonString(source['conversation_id']);
  if (id == null || id.isEmpty) return null;
  try {
    return GroupResponse.fromJson(source);
  } catch (_) {
    return null;
  }
}

GroupChangedEvent _groupEvent(String type, Map<String, dynamic> data) {
  final nested = jsonMap(data['group']);
  final source = nested ?? data;
  final ids = jsonStringList(data['changed_user_ids']);
  final nestedIds = jsonStringList(source['changed_user_ids']);
  final one = jsonString(data['user_id']) ?? jsonString(source['user_id']);
  return GroupChangedEvent(
    type,
    _groupFrom(data),
    actorId: jsonString(data['actor_id']) ?? jsonString(source['actor_id']),
    changedUserIds: ids.isNotEmpty
        ? ids
        : nestedIds.isNotEmpty
        ? nestedIds
        : (one == null || one.isEmpty)
        ? const []
        : [one],
  );
}

class GroupChangedEvent extends ServerWsEvent {
  const GroupChangedEvent(
    this.name,
    this.group, {
    this.actorId,
    this.changedUserIds = const [],
  });

  final String name;
  final GroupResponse? group;
  final String? actorId;
  final List<String> changedUserIds;
}

class PresenceUpdateEvent extends ServerWsEvent {
  const PresenceUpdateEvent({
    required this.userId,
    required this.online,
    this.lastSeenAt,
  });

  final String userId;
  final bool online;
  final DateTime? lastSeenAt;

  factory PresenceUpdateEvent.fromJson(Map<String, dynamic> json) {
    return PresenceUpdateEvent(
      userId: jsonString(json['user_id']) ?? '',
      online: jsonBool(json['online']) ?? false,
      lastSeenAt: jsonDate(json['last_seen_at']),
    );
  }
}

class WsErrorEvent extends ServerWsEvent {
  const WsErrorEvent({this.code, this.message});

  final String? code;
  final String? message;

  factory WsErrorEvent.fromJson(Map<String, dynamic> json) {
    return WsErrorEvent(
      code: jsonString(json['code']),
      message: jsonString(json['message']),
    );
  }
}

class MessageDeletedEvent extends ServerWsEvent {
  const MessageDeletedEvent({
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

  factory MessageDeletedEvent.fromJson(Map<String, dynamic> json) {
    return MessageDeletedEvent(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageIds: jsonStringList(json['message_ids']),
      forEveryone: jsonBool(json['for_everyone']) ?? false,
      deletedAt: jsonDate(json['deleted_at']),
      userId: jsonString(json['user_id']),
    );
  }
}

class MessageEditedEvent extends ServerWsEvent {
  const MessageEditedEvent({
    required this.messageId,
    required this.conversationId,
    required this.content,
    this.editedAt,
    this.senderId = '',
  });

  final String messageId;
  final String conversationId;
  final String content;
  final DateTime? editedAt;
  final String senderId;

  factory MessageEditedEvent.fromJson(Map<String, dynamic> json) {
    final nested = jsonMap(json['message']) ?? json;
    return MessageEditedEvent(
      messageId: jsonString(nested['id']) ?? jsonString(nested['message_id']) ?? '',
      conversationId:
          jsonString(nested['conversation_id']) ??
          jsonString(json['conversation_id']) ??
          '',
      content: jsonString(nested['content']) ?? '',
      editedAt: jsonDate(nested['edited_at']),
      senderId: jsonString(nested['sender_id']) ?? '',
    );
  }
}

class ConversationDeletedEvent extends ServerWsEvent {
  const ConversationDeletedEvent({
    required this.conversationId,
    this.deletedAt,
    this.userId,
  });

  final String conversationId;
  final DateTime? deletedAt;
  final String? userId;

  factory ConversationDeletedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationDeletedEvent(
      conversationId: jsonString(json['conversation_id']) ?? '',
      deletedAt: jsonDate(json['deleted_at']),
      userId: jsonString(json['user_id']),
    );
  }
}

class UserProfileUpdatedEvent extends ServerWsEvent {
  const UserProfileUpdatedEvent({
    required this.userId,
    this.username,
    this.displayName,
    this.profileImage,
  });

  final String userId;
  final String? username;
  final String? displayName;
  final String? profileImage;

  factory UserProfileUpdatedEvent.fromJson(Map<String, dynamic> json) {
    return UserProfileUpdatedEvent(
      userId: jsonString(json['user_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
    );
  }
}

class ContactNicknameUpdatedEvent extends ServerWsEvent {
  const ContactNicknameUpdatedEvent({required this.userId, this.nickname});

  final String userId;
  final String? nickname;

  factory ContactNicknameUpdatedEvent.fromJson(Map<String, dynamic> json) {
    return ContactNicknameUpdatedEvent(
      userId: jsonString(json['user_id']) ?? '',
      nickname: jsonString(json['nickname']),
    );
  }
}

class FriendLiveEvent extends ServerWsEvent {
  const FriendLiveEvent(this.type, [this.data = const {}]);

  final String type;
  final Map<String, dynamic> data;
}

class SessionReplacedEvent extends ServerWsEvent {
  const SessionReplacedEvent({required this.sessionId, this.reason});

  final String sessionId;
  final String? reason;

  factory SessionReplacedEvent.fromJson(Map<String, dynamic> json) {
    return SessionReplacedEvent(
      sessionId: jsonString(json['session_id']) ?? '',
      reason: jsonString(json['reason']),
    );
  }
}

class MessagePinnedEvent extends ServerWsEvent {
  const MessagePinnedEvent(this.change);

  final PinChange change;

  factory MessagePinnedEvent.fromJson(Map<String, dynamic> json) {
    return MessagePinnedEvent(PinChange.fromJson(json));
  }
}

class MessageUnpinnedEvent extends ServerWsEvent {
  const MessageUnpinnedEvent(this.change);

  final PinChange change;

  factory MessageUnpinnedEvent.fromJson(Map<String, dynamic> json) {
    return MessageUnpinnedEvent(PinChange.fromJson(json));
  }
}

class UnknownWsEvent extends ServerWsEvent {
  const UnknownWsEvent(this.type, [this.data = const {}]);

  final String type;
  final Map<String, dynamic> data;
}
