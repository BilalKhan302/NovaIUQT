import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/network/network.dart';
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
    return guardApi(
      () => _api.listConversations(
        limit: limit,
        offset: offset,
        cancelToken: cancelToken,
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
    CancelToken? cancelToken,
  }) {
    return guardApi(
      () => _api.history(
        conversationId: conversationId,
        limit: limit,
        cursor: cursor,
        cancelToken: cancelToken,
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

  Future<UnreadCountResponse> unreadCount() => guardApi(_api.unreadCount);

  Future<ConversationPage> listArchived({int limit = 50, int offset = 0}) {
    return guardApi(() => _api.listArchived(limit: limit, offset: offset));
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
}
