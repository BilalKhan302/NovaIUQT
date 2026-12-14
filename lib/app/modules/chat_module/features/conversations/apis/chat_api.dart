import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/network/network.dart';
import '../../messages/individual/models/message_models.dart';
import '../models/conversation_models.dart';

final chatApiProvider = Provider<ChatApi>(
  (ref) => ChatApi(ref.watch(dioProvider)),
);

class ChatApi {
  ChatApi(this._dio);

  final Dio _dio;

  Future<ConversationPage> listConversations({
    int limit = 20,
    int offset = 0,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.conversations,
      queryParameters: {'limit': limit, 'offset': offset},
      cancelToken: cancelToken,
    );
    return ConversationPage.fromJson(response.data ?? {});
  }

  Future<ConversationCreated> createConversation(
    CreateConversationRequest request,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.conversations,
      data: request.toJson(),
    );
    return ConversationCreated.fromJson(response.data ?? {});
  }

  Future<MessageHistoryPage> history({
    required String conversationId,
    int limit = 30,
    String? cursor,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.messages(conversationId),
      queryParameters: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
      cancelToken: cancelToken,
    );
    return MessageHistoryPage.fromJson(response.data ?? {});
  }

  Future<MessageDeleteResult> deleteMessages({
    required String conversationId,
    required List<String> messageIds,
    required bool forEveryone,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.deleteMessages(conversationId),
      data: {'message_ids': messageIds, 'for_everyone': forEveryone},
    );
    return MessageDeleteResult.fromJson(response.data ?? {});
  }

  Future<SentMessage> editMessage({
    required String conversationId,
    required String messageId,
    required String content,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.editMessage(conversationId, messageId),
      data: {'content': content},
    );
    return SentMessage.fromJson(response.data ?? {});
  }

  Future<void> deleteConversation(String conversationId) async {
    await _dio.delete<void>(ApiPaths.conversation(conversationId));
  }

  Future<SentMessage> sendText({
    required String conversationId,
    required SendTextRequest request,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.messages(conversationId),
      data: request.toJson(),
    );
    return SentMessage.fromJson(response.data ?? {});
  }

  Future<SentMessage> sendMedia({
    required String conversationId,
    required SendMediaMessageRequest request,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.mediaMessage(conversationId),
      data: request.toJson(),
    );
    return SentMessage.fromJson(response.data ?? {});
  }

  Future<MarkReadResponse> markRead({
    required String conversationId,
    required MarkReadRequest request,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.markRead(conversationId),
      data: request.toJson(),
    );
    return MarkReadResponse.fromJson(response.data ?? {});
  }

  Future<ConversationPage> listArchived({
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.archivedConversations,
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return ConversationPage.fromJson(response.data ?? {});
  }

  Future<Map<String, dynamic>> pin(String conversationId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.conversationPin(conversationId),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> unpin(String conversationId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.conversationPin(conversationId),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> archive(String conversationId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.conversationArchive(conversationId),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> unarchive(String conversationId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.conversationArchive(conversationId),
    );
    return response.data ?? {};
  }

  Future<UnreadCountResponse> unreadCount() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.unreadCount);
    return UnreadCountResponse.fromJson(response.data ?? {});
  }
}
