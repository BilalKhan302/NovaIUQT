import 'package:iuqt/app/core/utils/json_parse.dart';

import '../../features/messages/individual/models/message_models.dart';

class ChatMessageItem {
  const ChatMessageItem({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.messageType,
    required this.status,
    this.receiverId = '',
    this.sender,
    this.content = '',
    this.createdAt,
    this.cursor,
    this.mediaId,
    this.url,
    this.durationSeconds,
    this.localPath,
    this.uploadProgress,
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
  final String receiverId;
  final MessageSender? sender;
  final String messageType;
  final String content;
  final String status;
  final DateTime? createdAt;
  final String? cursor;
  final String? mediaId;
  final String? url;
  final int? durationSeconds;
  final String? localPath;
  final int? uploadProgress;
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

  bool get isLocal => id.startsWith('local-');

  factory ChatMessageItem.fromHistory(HistoryMessage message) {
    return ChatMessageItem(
      id: message.messageId,
      conversationId: message.conversationId,
      senderId: message.senderId,
      receiverId: message.receiverId ?? '',
      sender: message.sender,
      messageType: message.messageType,
      content: message.content ?? '',
      status: message.status,
      createdAt: message.createdAt,
      cursor: message.cursor,
      mediaId: message.mediaId,
      url: message.url,
      durationSeconds: message.durationSeconds,
      localPath: message.localPath,
      replyToId: message.replyToId,
      replyPreview: message.replyPreview,
      replyType: message.replyType,
      replyDeleted: message.replyDeleted,
      edited: message.edited,
      editedAt: message.editedAt,
      deleted: message.deleted,
      forwarded: message.forwarded,
      forwardedManyTimes: message.forwardedManyTimes,
      sharedContact: message.sharedContact,
    );
  }

  factory ChatMessageItem.fromSent(SentMessage message) {
    return ChatMessageItem(
      id: message.id,
      conversationId: message.conversationId,
      senderId: message.senderId,
      receiverId: message.receiverId ?? '',
      sender: message.sender,
      messageType: message.messageType,
      content: message.content ?? '',
      status: message.status,
      createdAt: message.createdAt,
      cursor: message.cursor,
      mediaId: message.mediaId,
      url: message.url,
      durationSeconds: message.durationSeconds,
      replyToId: message.replyToId,
      replyPreview: message.replyPreview,
      replyType: message.replyType,
      replyDeleted: message.replyDeleted,
      edited: message.edited,
      editedAt: message.editedAt,
      deleted: message.deleted,
      forwarded: message.forwarded,
      forwardedManyTimes: message.forwardedManyTimes,
      sharedContact: message.sharedContact,
    );
  }

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
    final reply = readReply(json);
    return ChatMessageItem(
      id: jsonString(json['id']) ?? '',
      conversationId: jsonString(json['conversation_id']) ?? '',
      senderId: jsonString(json['sender_id']) ?? '',
      receiverId: jsonString(json['receiver_id']) ?? '',
      sender: sender == null ? null : MessageSender.fromJson(sender),
      messageType: jsonString(json['message_type']) ?? 'text',
      content: jsonString(json['content']) ?? '',
      status: jsonString(json['status']) ?? 'sending',
      createdAt: jsonDate(json['created_at']),
      cursor: jsonString(json['cursor']),
      mediaId: jsonString(json['media_id']),
      url: jsonString(json['url']),
      durationSeconds: jsonInt(json['duration_seconds']),
      localPath: jsonString(json['local_path']),
      uploadProgress: jsonInt(json['upload_progress']),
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
    'receiver_id': receiverId,
    'sender': sender?.toJson(),
    'message_type': messageType,
    'content': content,
    'status': status,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'cursor': cursor,
    'media_id': mediaId,
    'url': url,
    'duration_seconds': durationSeconds,
    'local_path': localPath,
    'upload_progress': uploadProgress,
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

  HistoryMessage toHistory() {
    return HistoryMessage(
      messageId: id,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId.isEmpty ? null : receiverId,
      sender: sender,
      messageType: messageType,
      content: content,
      status: status,
      createdAt: createdAt,
      cursor: cursor,
      mediaId: mediaId,
      url: url,
      durationSeconds: durationSeconds,
      localPath: localPath,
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

  ChatMessageItem copyWith({
    String? status,
    String? content,
    String? cursor,
    String? mediaId,
    String? url,
    int? uploadProgress,
    String? localPath,
    String? replyToId,
    String? replyPreview,
    String? replyType,
    bool? replyDeleted,
    bool? edited,
    DateTime? editedAt,
    bool? deleted,
    bool clearMedia = false,
    MessageSender? sender,
  }) {
    return ChatMessageItem(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      sender: sender ?? this.sender,
      messageType: messageType,
      content: content ?? this.content,
      status: status ?? this.status,
      createdAt: createdAt,
      cursor: cursor ?? this.cursor,
      mediaId: clearMedia ? null : (mediaId ?? this.mediaId),
      url: clearMedia ? null : (url ?? this.url),
      durationSeconds: clearMedia ? null : durationSeconds,
      localPath: clearMedia ? null : (localPath ?? this.localPath),
      uploadProgress: uploadProgress ?? this.uploadProgress,
      replyToId: replyToId ?? this.replyToId,
      replyPreview: replyPreview ?? this.replyPreview,
      replyType: replyType ?? this.replyType,
      replyDeleted: replyDeleted ?? this.replyDeleted,
      edited: edited ?? this.edited,
      editedAt: editedAt ?? this.editedAt,
      deleted: deleted ?? this.deleted,
      forwarded: forwarded,
      forwardedManyTimes: forwardedManyTimes,
      sharedContact: clearMedia ? null : sharedContact,
    );
  }
}
