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
    );
  }

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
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
    );
  }

  ChatMessageItem copyWith({
    String? status,
    String? cursor,
    String? mediaId,
    String? url,
    int? uploadProgress,
    String? localPath,
  }) {
    return ChatMessageItem(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      sender: sender,
      messageType: messageType,
      content: content,
      status: status ?? this.status,
      createdAt: createdAt,
      cursor: cursor ?? this.cursor,
      mediaId: mediaId ?? this.mediaId,
      url: url ?? this.url,
      durationSeconds: durationSeconds,
      localPath: localPath ?? this.localPath,
      uploadProgress: uploadProgress ?? this.uploadProgress,
    );
  }
}
