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
  }) {
    return guardApi(
      () => _api.sendText(
        conversationId: conversationId,
        request: SendTextRequest(content: content),
      ),
    );
  }

  Future<SentMessage> sendMedia({
    required String conversationId,
    required String mediaId,
    required String type,
    int? durationSeconds,
  }) {
    return guardApi(
      () => _api.sendMedia(
        conversationId: conversationId,
        request: SendMediaMessageRequest(
          mediaId: mediaId,
          type: type,
          durationSeconds: durationSeconds,
        ),
      ),
    );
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
}
