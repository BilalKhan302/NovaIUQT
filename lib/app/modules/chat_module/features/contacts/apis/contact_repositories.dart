import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/network/network.dart';
import '../../../../../core/utils/json_parse.dart';
import '../../../../chat_module/features/auth/session/models/auth_models.dart';
import '../models/friend_models.dart';
import '../models/public_user.dart';
import 'friend_api.dart';
import 'user_api.dart';

final friendRepositoryProvider = Provider<FriendRepository>((ref) {
  return FriendRepository(ref.watch(friendApiProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(userApiProvider));
});

class FriendRepository {
  FriendRepository(this._api);

  final FriendApi _api;

  Future<FriendRequest> send(String receiverId) {
    return guardApi(() => _api.send(SendFriendRequest(receiverId: receiverId)));
  }

  Future<ReceivedFriendRequestsResponse> received() => guardApi(_api.received);

  Future<SentFriendRequestsResponse> sent() => guardApi(_api.sent);

  Future<FriendRequest> accept(String requestId) =>
      guardApi(() => _api.accept(requestId));

  Future<FriendRequest> reject(String requestId) =>
      guardApi(() => _api.reject(requestId));

  Future<FriendRequest> cancel(String requestId) =>
      guardApi(() => _api.cancel(requestId));

  Future<FriendListResponse> list({int limit = 20, int offset = 0}) {
    return shareInFlight(
      'friends:$limit:$offset',
      () => guardApi(() => _api.list(limit: limit, offset: offset)),
    );
  }

  Future<MessageResponse> remove(String userId) =>
      guardApi(() => _api.remove(userId));

  Future<FriendshipStatus> status(String userId) =>
      guardApi(() => _api.status(userId));

  Future<void> block(String userId) => guardApi(() => _api.block(userId));

  Future<void> unblock(String userId) => guardApi(() => _api.unblock(userId));

  Future<String?> setNickname(String userId, String nickname) {
    return guardApi(() async {
      final json = await _api.setNickname(userId, nickname);
      return jsonString(json['nickname']);
    });
  }

  Future<void> clearNickname(String userId) =>
      guardApi(() => _api.clearNickname(userId));
}

class UserRepository {
  UserRepository(this._api);

  final UserApi _api;

  Future<PublicUser> searchByUsername(String username) {
    return guardApi(() => _api.searchByUsername(username));
  }

  Future<PublicUser> searchByPhone({
    required String countryCode,
    required String phoneNumber,
  }) {
    return guardApi(
      () => _api.searchByPhone(
        countryCode: countryCode,
        phoneNumber: phoneNumber,
      ),
    );
  }
}
