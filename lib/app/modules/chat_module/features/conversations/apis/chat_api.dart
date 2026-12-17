import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/network/network.dart';
import '../../messages/individual/models/chat_feature_models.dart';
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
    String direction = 'latest',
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.messages(conversationId),
      queryParameters: {
        'limit': limit,
        'direction': direction,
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

  Future<void> ackDelivered({
    required String conversationId,
    required MarkReadRequest request,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.markDelivered(conversationId),
      data: request.toJson(),
    );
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

  Future<PinChange> pinMessage({
    required String conversationId,
    required String messageId,
    required String duration,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.messagePin(conversationId, messageId),
      data: {'duration': duration},
    );
    return PinChange.fromJson(response.data ?? {});
  }

  Future<PinChange> unpinMessage({
    required String conversationId,
    required String messageId,
  }) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.messagePin(conversationId, messageId),
    );
    return PinChange.fromJson(response.data ?? {});
  }

  Future<List<PinnedMessage>> listPins(String conversationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.conversationPins(conversationId),
    );
    return readPinnedMessages(response.data?['items']);
  }

  Future<MediaGalleryPage> media({
    required String conversationId,
    required String type,
    int limit = 20,
    String? cursor,
    bool? includeCounts,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.conversationMedia(conversationId),
      queryParameters: {
        'type': type,
        'limit': limit,
        'cursor': ?((cursor == null || cursor.isEmpty) ? null : cursor),
        'include_counts': ?includeCounts,
      },
    );
    return MediaGalleryPage.fromJson(response.data ?? {});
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
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.messageSearch(conversationId),
      queryParameters: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (date != null && date.isNotEmpty) 'date': date,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
        'tz_offset_minutes': tzOffsetMinutes,
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return MessageSearchPage.fromJson(response.data ?? {});
  }

  Future<AroundPage> around({
    required String conversationId,
    required String messageId,
    int before = 40,
    int after = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.messageAround(conversationId, messageId),
      queryParameters: {'before': before, 'after': after},
    );
    return AroundPage.fromJson(response.data ?? {});
  }

  Future<ForwardResult> forwardMessages({
    required String sourceConversationId,
    required List<String> messageIds,
    List<String> targetUserIds = const [],
    List<String> targetConversationIds = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.forwardMessages,
      data: {
        'source_conversation_id': sourceConversationId,
        'message_ids': messageIds,
        'target_user_ids': targetUserIds,
        'target_conversation_ids': targetConversationIds,
      },
    );
    return ForwardResult.fromJson(response.data ?? {});
  }

  Future<ForwardResult> shareContact({
    required String contactUserId,
    List<String> targetUserIds = const [],
    List<String> targetConversationIds = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.shareContact,
      data: {
        'contact_user_id': contactUserId,
        'target_user_ids': targetUserIds,
        'target_conversation_ids': targetConversationIds,
      },
    );
    return ForwardResult.fromJson(response.data ?? {});
  }

  Future<SentMessage> sendContact({
    required String conversationId,
    required String contactUserId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.sendContact(conversationId),
      data: {'contact_user_id': contactUserId},
    );
    return SentMessage.fromJson(response.data ?? {});
  }

  Future<UnreadCountResponse> unreadCount() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.unreadCount);
    return UnreadCountResponse.fromJson(response.data ?? {});
  }
}
