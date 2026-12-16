import 'package:iuqt/app/core/utils/json_parse.dart';

class SendFriendRequest {
  const SendFriendRequest({required this.receiverId});

  final String receiverId;

  Map<String, dynamic> toJson() => {'receiver_id': receiverId};
}

class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String senderId;
  final String receiverId;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null) throw const FormatException('Friend request is missing id');
    return FriendRequest(
      id: id,
      senderId: jsonString(json['sender_id']) ?? '',
      receiverId: jsonString(json['receiver_id']) ?? '',
      status: jsonString(json['status']) ?? '',
      createdAt: jsonDate(json['created_at']),
      updatedAt: jsonDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sender_id': senderId,
    'receiver_id': receiverId,
    'status': status,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
  };
}

class ReceivedFriendRequest {
  const ReceivedFriendRequest({
    required this.id,
    required this.senderId,
    this.username,
    this.displayName,
    this.profileImage,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final DateTime? createdAt;

  String get label => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (username ?? senderId);

  factory ReceivedFriendRequest.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null) {
      throw const FormatException('Received request is missing id');
    }
    return ReceivedFriendRequest(
      id: id,
      senderId: jsonString(json['sender_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      createdAt: jsonDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sender_id': senderId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'created_at': createdAt?.toUtc().toIso8601String(),
  };
}

class ReceivedFriendRequestsResponse {
  const ReceivedFriendRequestsResponse({required this.items});

  final List<ReceivedFriendRequest> items;

  factory ReceivedFriendRequestsResponse.fromJson(Map<String, dynamic> json) {
    return ReceivedFriendRequestsResponse(
      items: [
        for (final item in jsonMapList(json['items']))
          ReceivedFriendRequest.fromJson(item),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
  };
}

class SentFriendRequest {
  const SentFriendRequest({
    required this.id,
    required this.receiverId,
    this.username,
    this.displayName,
    this.profileImage,
    this.createdAt,
  });

  final String id;
  final String receiverId;
  final String? username;
  final String? displayName;
  final String? profileImage;
  final DateTime? createdAt;

  String get label => (displayName != null && displayName!.isNotEmpty)
      ? displayName!
      : (username ?? receiverId);

  factory SentFriendRequest.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null) throw const FormatException('Sent request is missing id');
    return SentFriendRequest(
      id: id,
      receiverId: jsonString(json['receiver_id']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
      createdAt: jsonDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'receiver_id': receiverId,
    'username': username,
    'display_name': displayName,
    'profile_image': profileImage,
    'created_at': createdAt?.toUtc().toIso8601String(),
  };
}

class SentFriendRequestsResponse {
  const SentFriendRequestsResponse({required this.items});

  final List<SentFriendRequest> items;

  factory SentFriendRequestsResponse.fromJson(Map<String, dynamic> json) {
    return SentFriendRequestsResponse(
      items: [
        for (final item in jsonMapList(json['items']))
          SentFriendRequest.fromJson(item),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
  };
}

class FriendSummary {
  const FriendSummary({
    required this.id,
    this.username,
    this.displayName,
    this.nickname,
    this.profileImage,
    this.friendsSince,
  });

  final String id;
  final String? username;
  final String? displayName;
  final String? nickname;
  final String? profileImage;
  final DateTime? friendsSince;

  String get label {
    if (nickname != null && nickname!.isNotEmpty) return nickname!;
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    return username ?? id;
  }

  FriendSummary copyWith({
    String? nickname,
    bool clearNickname = false,
    String? displayName,
    String? username,
    String? profileImage,
    bool clearImage = false,
  }) {
    return FriendSummary(
      id: id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      nickname: clearNickname ? null : (nickname ?? this.nickname),
      profileImage: clearImage ? null : (profileImage ?? this.profileImage),
      friendsSince: friendsSince,
    );
  }

  factory FriendSummary.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']);
    if (id == null) throw const FormatException('Friend is missing id');
    return FriendSummary(
      id: id,
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      nickname: jsonString(json['nickname']),
      profileImage: jsonString(json['profile_image']),
      friendsSince: jsonDate(json['friends_since']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': displayName,
    'nickname': nickname,
    'profile_image': profileImage,
    'friends_since': friendsSince?.toUtc().toIso8601String(),
  };
}

class FriendListResponse {
  const FriendListResponse({
    required this.items,
    required this.limit,
    required this.offset,
    required this.total,
  });

  final List<FriendSummary> items;
  final int limit;
  final int offset;
  final int total;

  factory FriendListResponse.fromJson(Map<String, dynamic> json) {
    return FriendListResponse(
      items: [
        for (final item in jsonMapList(json['items']))
          FriendSummary.fromJson(item),
      ],
      limit: jsonInt(json['limit']) ?? itemsLength(json),
      offset: jsonInt(json['offset']) ?? 0,
      total: jsonInt(json['total']) ?? 0,
    );
  }

  static int itemsLength(Map<String, dynamic> json) =>
      jsonMapList(json['items']).length;

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
    'limit': limit,
    'offset': offset,
    'total': total,
  };
}

class FriendshipStatus {
  const FriendshipStatus({
    required this.userId,
    required this.status,
    this.requestId,
    this.nickname,
  });

  final String userId;
  final String status;
  final String? requestId;
  final String? nickname;

  factory FriendshipStatus.fromJson(Map<String, dynamic> json) {
    return FriendshipStatus(
      userId: jsonString(json['user_id']) ?? '',
      status: jsonString(json['status']) ?? 'none',
      requestId: jsonString(json['request_id']),
      nickname: jsonString(json['nickname']),
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'status': status,
    'request_id': requestId,
  };
}

/// Friendship answers already on this phone, so a profile can show
/// Message or Add friend before the status request returns.
class FriendRelationCache {
  static final _saved = <String, FriendshipStatus>{};

  static FriendshipStatus? read(String userId) => _saved[userId];

  static void save(FriendshipStatus status) {
    if (status.userId.isEmpty) return;
    _saved[status.userId] = status;
  }

  static void rememberFriends(Iterable<String> userIds) {
    for (final id in userIds) {
      if (id.isEmpty) continue;
      save(FriendshipStatus(userId: id, status: 'friends'));
    }
  }

  static void rememberSent(Iterable<String> userIds) {
    for (final id in userIds) {
      if (id.isEmpty || _saved[id]?.status == 'friends') continue;
      save(FriendshipStatus(userId: id, status: 'request_sent'));
    }
  }

  static void rememberReceived(Iterable<({String userId, String? requestId})> items) {
    for (final item in items) {
      if (item.userId.isEmpty || _saved[item.userId]?.status == 'friends') continue;
      save(
        FriendshipStatus(
          userId: item.userId,
          status: 'request_received',
          requestId: item.requestId,
        ),
      );
    }
  }
}
