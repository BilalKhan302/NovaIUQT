import 'package:iuqt/app/core/utils/json_parse.dart';

import 'message_models.dart';

class PinnedMessage {
  const PinnedMessage({
    required this.messageId,
    this.pinnedBy,
    this.pinnedAt,
    this.expiresAt,
    this.messageType = 'text',
    this.content = '',
    this.deleted = false,
  });

  final String messageId;
  final String? pinnedBy;
  final DateTime? pinnedAt;
  final DateTime? expiresAt;
  final String messageType;
  final String content;
  final bool deleted;

  bool get active {
    if (deleted || messageId.isEmpty) return false;
    final expires = expiresAt;
    if (expires == null) return true;
    return expires.toUtc().isAfter(DateTime.now().toUtc());
  }

  String preview(String fallback) {
    if (deleted) return fallback;
    final text = content.trim();
    if (text.isNotEmpty) return text;
    return messageType;
  }

  factory PinnedMessage.fromJson(Map<String, dynamic> json) {
    return PinnedMessage(
      messageId: jsonString(json['message_id']) ?? '',
      pinnedBy: jsonString(json['pinned_by']),
      pinnedAt: jsonDate(json['pinned_at']),
      expiresAt: jsonDate(json['expires_at']),
      messageType: jsonString(json['message_type']) ?? 'text',
      content: jsonString(json['content']) ?? '',
      deleted: jsonBool(json['deleted']) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'message_id': messageId,
    'pinned_by': pinnedBy,
    'pinned_at': pinnedAt?.toUtc().toIso8601String(),
    'expires_at': expiresAt?.toUtc().toIso8601String(),
    'message_type': messageType,
    'content': content,
    'deleted': deleted,
  };
}

List<PinnedMessage> readPinnedMessages(Object? value) {
  return [
    for (final item in jsonMapList(value))
      if (PinnedMessage.fromJson(item).messageId.isNotEmpty)
        PinnedMessage.fromJson(item),
  ].where((item) => item.active).toList();
}

class PinChange {
  const PinChange({
    required this.conversationId,
    required this.messageId,
    required this.pinnedMessages,
    this.unpinned = false,
    this.reason,
  });

  final String conversationId;
  final String messageId;
  final List<PinnedMessage> pinnedMessages;
  final bool unpinned;
  final String? reason;

  factory PinChange.fromJson(Map<String, dynamic> json) {
    return PinChange(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messageId: jsonString(json['message_id']) ?? '',
      pinnedMessages: readPinnedMessages(json['pinned_messages']),
      unpinned: jsonBool(json['unpinned']) ?? false,
      reason: jsonString(json['reason']),
    );
  }
}

class GalleryItem {
  const GalleryItem({
    required this.messageId,
    required this.messageType,
    this.mediaId,
    this.url,
    this.filename,
    this.mimeType,
    this.fileSize,
    this.durationSeconds,
    this.senderId,
    this.sender,
    this.createdAt,
    this.cursor,
    this.linkUrl,
    this.contentPreview,
    this.localPath,
  });

  final String messageId;
  final String messageType;
  final String? mediaId;
  final String? url;
  final String? filename;
  final String? mimeType;
  final int? fileSize;
  final int? durationSeconds;
  final String? senderId;
  final MessageSender? sender;
  final DateTime? createdAt;
  final String? cursor;
  final String? linkUrl;
  final String? contentPreview;
  final String? localPath;

  String get key =>
      messageType == 'links' ? '$messageId|${linkUrl ?? ''}' : messageId;

  GalleryItem copyWith({String? localPath}) {
    return GalleryItem(
      messageId: messageId,
      messageType: messageType,
      mediaId: mediaId,
      url: url,
      filename: filename,
      mimeType: mimeType,
      fileSize: fileSize,
      durationSeconds: durationSeconds,
      senderId: senderId,
      sender: sender,
      createdAt: createdAt,
      cursor: cursor,
      linkUrl: linkUrl,
      contentPreview: contentPreview,
      localPath: localPath ?? this.localPath,
    );
  }

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    final sender = jsonMap(json['sender']);
    return GalleryItem(
      messageId: jsonString(json['message_id']) ?? '',
      messageType: jsonString(json['message_type']) ?? '',
      mediaId: jsonString(json['media_id']),
      url: jsonString(json['url']),
      filename: jsonString(json['filename']),
      mimeType: jsonString(json['mime_type']),
      fileSize: jsonInt(json['file_size']),
      durationSeconds: jsonInt(json['duration_seconds']),
      senderId: jsonString(json['sender_id']),
      sender: sender == null ? null : MessageSender.fromJson(sender),
      createdAt: jsonDate(json['created_at']),
      cursor: jsonString(json['cursor']),
      linkUrl: jsonString(json['link_url']),
      contentPreview: jsonString(json['content_preview']),
    );
  }
}

class MediaGalleryPage {
  const MediaGalleryPage({
    required this.conversationId,
    required this.type,
    required this.items,
    required this.limit,
    required this.hasMore,
    this.counts = const {},
    this.nextCursor,
  });

  final String conversationId;
  final String type;
  final Map<String, int> counts;
  final List<GalleryItem> items;
  final int limit;
  final String? nextCursor;
  final bool hasMore;

  factory MediaGalleryPage.fromJson(Map<String, dynamic> json) {
    final counts = jsonMap(json['counts']);
    return MediaGalleryPage(
      conversationId: jsonString(json['conversation_id']) ?? '',
      type: jsonString(json['type']) ?? '',
      counts: {
        for (final entry in counts?.entries ?? const <MapEntry<String, dynamic>>[])
          if (jsonInt(entry.value) != null) entry.key: jsonInt(entry.value)!,
      },
      items: [
        for (final item in jsonMapList(json['items'])) GalleryItem.fromJson(item),
      ],
      limit: jsonInt(json['limit']) ?? 20,
      nextCursor: jsonString(json['next_cursor']),
      hasMore: jsonBool(json['has_more']) ?? false,
    );
  }
}

class MessageSearchPage {
  const MessageSearchPage({
    required this.items,
    required this.limit,
    required this.hasMore,
    this.nextCursor,
    this.query = '',
    this.date,
    this.dateFrom,
    this.dateTo,
  });

  final List<HistoryMessage> items;
  final int limit;
  final String? nextCursor;
  final bool hasMore;
  final String query;
  final String? date;
  final String? dateFrom;
  final String? dateTo;

  factory MessageSearchPage.fromJson(Map<String, dynamic> json) {
    return MessageSearchPage(
      items: [
        for (final item in jsonMapList(json['items'])) HistoryMessage.fromJson(item),
      ],
      limit: jsonInt(json['limit']) ?? 20,
      nextCursor: jsonString(json['next_cursor']),
      hasMore: jsonBool(json['has_more']) ?? false,
      query: jsonString(json['query']) ?? '',
      date: jsonString(json['date']),
      dateFrom: jsonString(json['date_from']),
      dateTo: jsonString(json['date_to']),
    );
  }
}

class AroundPage {
  const AroundPage({
    required this.items,
    required this.targetMessageId,
    required this.hasMoreBefore,
    required this.hasMoreAfter,
    this.beforeCursor,
    this.afterCursor,
    this.canMessage = true,
  });

  final List<HistoryMessage> items;
  final String targetMessageId;
  final bool hasMoreBefore;
  final bool hasMoreAfter;
  final String? beforeCursor;
  final String? afterCursor;
  final bool canMessage;

  factory AroundPage.fromJson(Map<String, dynamic> json) {
    return AroundPage(
      items: [
        for (final item in jsonMapList(json['items'])) HistoryMessage.fromJson(item),
      ],
      targetMessageId: jsonString(json['target_message_id']) ?? '',
      hasMoreBefore: jsonBool(json['has_more_before']) ?? false,
      hasMoreAfter: jsonBool(json['has_more_after']) ?? false,
      beforeCursor: jsonString(json['before_cursor']),
      afterCursor: jsonString(json['after_cursor']),
      canMessage: jsonBool(json['can_message']) ?? true,
    );
  }
}

class ForwardTarget {
  const ForwardTarget({required this.conversationId, required this.messages});

  final String conversationId;
  final List<SentMessage> messages;

  factory ForwardTarget.fromJson(Map<String, dynamic> json) {
    return ForwardTarget(
      conversationId: jsonString(json['conversation_id']) ?? '',
      messages: [
        for (final item in jsonMapList(json['messages'])) SentMessage.fromJson(item),
      ],
    );
  }
}

class ForwardResult {
  const ForwardResult({required this.targets});

  final List<ForwardTarget> targets;

  factory ForwardResult.fromJson(Map<String, dynamic> json) {
    return ForwardResult(
      targets: [
        for (final item in jsonMapList(json['targets'])) ForwardTarget.fromJson(item),
      ],
    );
  }
}
