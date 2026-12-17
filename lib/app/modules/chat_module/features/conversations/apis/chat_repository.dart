import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/network/network.dart';
import '../../messages/individual/models/chat_feature_models.dart';
import '../../messages/individual/models/message_models.dart';
import '../models/conversation_models.dart';
import 'chat_api.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.watch(chatApiProvider));
});

class ChatRepository {
  ChatRepository(this._api);

  final ChatApi _api;

  Future<ConversationPage> listConversations({
    int limit = 20,
    int offset = 0,
    CancelToken? cancelToken,
  }) {
    return shareInFlight(
      'conversations:$limit:$offset',
      () => guardApi(
        () => _api.listConversations(
          limit: limit,
          offset: offset,
          cancelToken: cancelToken,
        ),
      ),
    );
  }

  Future<ConversationCreated> createConversation(String receiverId) {
    return guardApi(
      () => _api.createConversation(
        CreateConversationRequest(receiverId: receiverId),
      ),
    );
  }

  Future<MessageHistoryPage> history({
    required String conversationId,
    int limit = 30,
    String? cursor,
    String direction = 'latest',
    CancelToken? cancelToken,
  }) {
    return shareInFlight(
      'history:$conversationId:$limit:$direction:${cursor ?? ''}',
      () => guardApi(
        () => _api.history(
          conversationId: conversationId,
          limit: limit,
          cursor: cursor,
          direction: direction,
          cancelToken: cancelToken,
        ),
      ),
    );
  }

  Future<SentMessage> sendText({
    required String conversationId,
    required String content,
    String? replyToMessageId,
  }) {
    return guardApi(
      () => _api.sendText(
        conversationId: conversationId,
        request: SendTextRequest(
          content: content,
          replyToMessageId: replyToMessageId,
        ),
      ),
    );
  }

  Future<SentMessage> sendMedia({
    required String conversationId,
    required String mediaId,
    required String type,
    int? durationSeconds,
    String? replyToMessageId,
  }) {
    return guardApi(
      () => _api.sendMedia(
        conversationId: conversationId,
        request: SendMediaMessageRequest(
          mediaId: mediaId,
          type: type,
          durationSeconds: durationSeconds,
          replyToMessageId: replyToMessageId,
        ),
      ),
    );
  }

  Future<MessageDeleteResult> deleteMessages({
    required String conversationId,
    required List<String> messageIds,
    required bool forEveryone,
  }) {
    return guardApi(
      () => _api.deleteMessages(
        conversationId: conversationId,
        messageIds: messageIds,
        forEveryone: forEveryone,
      ),
    );
  }

  Future<SentMessage> editMessage({
    required String conversationId,
    required String messageId,
    required String content,
  }) {
    return guardApi(
      () => _api.editMessage(
        conversationId: conversationId,
        messageId: messageId,
        content: content,
      ),
    );
  }

  Future<void> deleteConversation(String conversationId) {
    return guardApi(() => _api.deleteConversation(conversationId));
  }

  Future<MarkReadResponse> markRead({
    required String conversationId,
    required List<String> messageIds,
  }) {
    return guardApi(
      () => _api.markRead(
        conversationId: conversationId,
        request: MarkReadRequest(messageIds: messageIds),
      ),
    );
  }

  Future<void> ackDelivered({
    required String conversationId,
    required List<String> messageIds,
  }) {
    return guardApi(
      () => _api.ackDelivered(
        conversationId: conversationId,
        request: MarkReadRequest(messageIds: messageIds),
      ),
    );
  }

  Future<UnreadCountResponse> unreadCount() {
    return shareInFlight('unread', () => guardApi(_api.unreadCount));
  }

  Future<ConversationPage> listArchived({int limit = 50, int offset = 0}) {
    return shareInFlight(
      'archived:$limit:$offset',
      () => guardApi(() => _api.listArchived(limit: limit, offset: offset)),
    );
  }

  Future<void> setPinned(String conversationId, {required bool pinned}) {
    return guardApi(
      () => pinned ? _api.pin(conversationId) : _api.unpin(conversationId),
    );
  }

  Future<void> setArchived(String conversationId, {required bool archived}) {
    return guardApi(
      () => archived
          ? _api.archive(conversationId)
          : _api.unarchive(conversationId),
    );
  }

  Future<PinChange> pinMessage({
    required String conversationId,
    required String messageId,
    required String duration,
  }) {
    return guardApi(
      () => _api.pinMessage(
        conversationId: conversationId,
        messageId: messageId,
        duration: duration,
      ),
    );
  }

  Future<PinChange> unpinMessage({
    required String conversationId,
    required String messageId,
  }) {
    return guardApi(
      () => _api.unpinMessage(
        conversationId: conversationId,
        messageId: messageId,
      ),
    );
  }

  Future<List<PinnedMessage>> listPins(String conversationId) {
    return guardApi(() => _api.listPins(conversationId));
  }

  Future<MediaGalleryPage> media({
    required String conversationId,
    required String type,
    int limit = 20,
    String? cursor,
    bool? includeCounts,
  }) {
    return guardApi(
      () => _api.media(
        conversationId: conversationId,
        type: type,
        limit: limit,
        cursor: cursor,
        includeCounts: includeCounts,
      ),
    );
  }

  Future<MessageSearchPage> searchMessages({
    required String conversationId,
    String? query,
    String? date,
    String? dateFrom,
    String? dateTo,
    required int tzOffsetMinutes,
    int limit = 20,
    String? cursor,
  }) {
    return guardApi(
      () => _api.searchMessages(
        conversationId: conversationId,
        query: query,
        date: date,
        dateFrom: dateFrom,
        dateTo: dateTo,
        tzOffsetMinutes: tzOffsetMinutes,
        limit: limit,
        cursor: cursor,
      ),
    );
  }

  Future<AroundPage> around({
    required String conversationId,
    required String messageId,
    int before = 40,
    int after = 20,
  }) {
    return guardApi(
      () => _api.around(
        conversationId: conversationId,
        messageId: messageId,
        before: before,
        after: after,
      ),
    );
  }

  Future<ForwardResult> forwardMessages({
    required String sourceConversationId,
    required List<String> messageIds,
    List<String> targetUserIds = const [],
    List<String> targetConversationIds = const [],
  }) {
    return guardApi(
      () => _api.forwardMessages(
        sourceConversationId: sourceConversationId,
        messageIds: messageIds,
        targetUserIds: targetUserIds,
        targetConversationIds: targetConversationIds,
      ),
    );
  }

  Future<ForwardResult> shareContact({
    required String contactUserId,
    List<String> targetUserIds = const [],
    List<String> targetConversationIds = const [],
  }) {
    return guardApi(
      () => _api.shareContact(
        contactUserId: contactUserId,
        targetUserIds: targetUserIds,
        targetConversationIds: targetConversationIds,
      ),
    );
  }

  Future<SentMessage> sendContact({
    required String conversationId,
    required String contactUserId,
  }) {
    return guardApi(
      () => _api.sendContact(
        conversationId: conversationId,
        contactUserId: contactUserId,
      ),
    );
  }
}
