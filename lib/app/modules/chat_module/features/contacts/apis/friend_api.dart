import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/network/network.dart';
import '../../../../chat_module/features/auth/session/models/auth_models.dart';
import '../models/friend_models.dart';

final friendApiProvider = Provider<FriendApi>((ref) {
  return FriendApi(ref.watch(dioProvider));
});

class FriendApi {
  FriendApi(this._dio);

  final Dio _dio;

  Future<FriendRequest> send(SendFriendRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.friendRequests,
      data: request.toJson(),
    );
    return FriendRequest.fromJson(response.data ?? {});
  }

  Future<ReceivedFriendRequestsResponse> received() async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.friendRequestsReceived,
    );
    return ReceivedFriendRequestsResponse.fromJson(response.data ?? {});
  }

  Future<SentFriendRequestsResponse> sent() async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.friendRequestsSent,
    );
    return SentFriendRequestsResponse.fromJson(response.data ?? {});
  }

  Future<FriendRequest> accept(String requestId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.friendRequestAccept(requestId),
    );
    return FriendRequest.fromJson(response.data ?? {});
  }

  Future<FriendRequest> reject(String requestId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.friendRequestReject(requestId),
    );
    return FriendRequest.fromJson(response.data ?? {});
  }

  Future<FriendRequest> cancel(String requestId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.friendRequest(requestId),
    );
    return FriendRequest.fromJson(response.data ?? {});
  }

  Future<FriendListResponse> list({int limit = 20, int offset = 0}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.friends,
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return FriendListResponse.fromJson(response.data ?? {});
  }

  Future<MessageResponse> remove(String userId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      ApiPaths.friend(userId),
    );
    return MessageResponse.fromJson(response.data ?? {});
  }

  Future<Map<String, dynamic>> setNickname(String userId, String nickname) async {
    final response = await _dio.put<Map<String, dynamic>>(
      ApiPaths.friendNickname(userId),
      data: {'nickname': nickname},
    );
    return response.data ?? {};
  }

  Future<void> clearNickname(String userId) async {
    await _dio.delete<void>(ApiPaths.friendNickname(userId));
  }

  Future<void> block(String userId) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.friendBlock,
      data: {'user_id': userId},
    );
  }

  Future<void> unblock(String userId) async {
    await _dio.delete<Map<String, dynamic>>(ApiPaths.friendUnblock(userId));
  }

  Future<FriendshipStatus> status(String userId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.friendStatus(userId),
    );
    return FriendshipStatus.fromJson(response.data ?? {});
  }
}
