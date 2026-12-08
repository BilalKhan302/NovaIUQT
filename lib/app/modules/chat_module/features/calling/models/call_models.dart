import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/utils/json_parse.dart';

class LiveKitSession {
  const LiveKitSession({
    required this.url,
    required this.token,
    required this.roomName,
  });

  final String url;
  final String token;
  final String roomName;

  factory LiveKitSession.fromJson(Map<String, dynamic> json) {
    return LiveKitSession(
      url: jsonString(json['url']) ?? '',
      token: jsonString(json['token']) ?? '',
      roomName: jsonString(json['room_name']) ?? '',
    );
  }

  bool get canConnect => url.isNotEmpty && token.isNotEmpty;
}

class CallParticipant {
  const CallParticipant({
    required this.userId,
    required this.role,
    required this.status,
    this.username,
    this.displayName,
    this.profileImage,
  });

  final String userId;
  final String role;
  final String status;
  final String? username;
  final String? displayName;
  final String? profileImage;

  String get label {
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    if (username != null && username!.isNotEmpty) return username!;
    return userId;
  }

  bool get isJoined => status == 'joined';
  bool get isRinging => status == 'ringing';

  factory CallParticipant.fromJson(Map<String, dynamic> json) {
    return CallParticipant(
      userId: jsonString(json['user_id']) ?? '',
      role: jsonString(json['role']) ?? '',
      status: jsonString(json['status']) ?? '',
      username: jsonString(json['username']),
      displayName: jsonString(json['display_name']),
      profileImage: jsonString(json['profile_image']),
    );
  }
}

class CallRecord {
  const CallRecord({
    required this.id,
    required this.type,
    required this.mediaMode,
    required this.status,
    required this.participants,
    this.endedReason,
    this.conversationId,
    this.createdBy,
    this.ringingExpiresAt,
    this.answeredAt,
    this.createdAt,
    this.durationSeconds,
    this.midCallInvite = false,
  });

  final String id;
  final String type;
  final String mediaMode;
  final String status;
  final String? endedReason;
  final String? conversationId;
  final String? createdBy;
  final List<CallParticipant> participants;
  final DateTime? ringingExpiresAt;
  final DateTime? answeredAt;
  final DateTime? createdAt;
  final int? durationSeconds;
  final bool midCallInvite;

  bool get isGroup => type == 'group';
  bool get isRinging => status == 'ringing';
  bool get isActive => status == 'active';
  bool get isEnded => status == 'ended';
  bool get isVideo => mediaMode == 'video';

  int get joinedCount => participants.where((item) => item.isJoined).length;

  CallParticipant? participantFor(String? userId) {
    if (userId == null) return null;
    for (final item in participants) {
      if (item.userId == userId) return item;
    }
    return null;
  }

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    final id = jsonString(json['id']) ?? jsonString(json['call_id']) ?? '';
    return CallRecord(
      id: id,
      type: jsonString(json['type']) ?? 'private',
      mediaMode: jsonString(json['media_mode']) ?? 'voice',
      status: jsonString(json['status']) ?? '',
      endedReason: jsonString(json['ended_reason']),
      conversationId: jsonString(json['conversation_id']),
      createdBy: jsonString(json['created_by']),
      participants: [
        for (final item in jsonMapList(json['participants']))
          CallParticipant.fromJson(item),
      ],
      ringingExpiresAt: jsonDate(json['ringing_expires_at']),
      answeredAt: jsonDate(json['answered_at']),
      createdAt: jsonDate(json['created_at']),
      durationSeconds: jsonInt(json['duration_seconds']),
      midCallInvite: jsonBool(json['mid_call_invite']) ?? false,
    );
  }

  /// Socket `call.incoming` is a summary, not a full Call object.
  factory CallRecord.fromIncoming(Map<String, dynamic> json) {
    final caller = jsonMap(json['caller']);
    final callerId = jsonString(caller?['user_id']);
    return CallRecord(
      id: jsonString(json['call_id']) ?? '',
      type: jsonString(json['type']) ?? 'private',
      mediaMode: jsonString(json['media_mode']) ?? 'voice',
      status: jsonString(json['status']) ?? 'ringing',
      conversationId: jsonString(json['conversation_id']),
      ringingExpiresAt: jsonDate(json['ringing_expires_at']),
      midCallInvite: jsonBool(json['mid_call_invite']) ?? false,
      createdBy: callerId,
      participants: [
        if (callerId != null)
          CallParticipant(
            userId: callerId,
            role: 'caller',
            status: 'joined',
            username: jsonString(caller?['username']),
            displayName: jsonString(caller?['display_name']),
            profileImage: jsonString(caller?['profile_image']),
          ),
      ],
    );
  }
}

class CallActionResponse {
  const CallActionResponse({required this.call, this.livekit});

  final CallRecord call;
  final LiveKitSession? livekit;

  factory CallActionResponse.fromJson(Map<String, dynamic> json) {
    final wrapped = jsonMap(json['call']);
    final call = CallRecord.fromJson(wrapped ?? json);
    final media = jsonMap(json['livekit']);
    final livekit = media == null ? null : LiveKitSession.fromJson(media);
    return CallActionResponse(
      call: call,
      livekit: livekit != null && livekit.canConnect ? livekit : null,
    );
  }
}

class CallHistoryPage {
  const CallHistoryPage({
    required this.items,
    required this.limit,
    required this.offset,
    required this.total,
  });

  final List<CallRecord> items;
  final int limit;
  final int offset;
  final int total;

  factory CallHistoryPage.fromJson(Map<String, dynamic> json) {
    return CallHistoryPage(
      items: [for (final item in jsonMapList(json['items'])) CallRecord.fromJson(item)],
      limit: jsonInt(json['limit']) ?? 20,
      offset: jsonInt(json['offset']) ?? 0,
      total: jsonInt(json['total']) ?? 0,
    );
  }
}

String callImageUrl(String? path) {
  if (path == null || path.isEmpty) return '';
  if (path.startsWith('http')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return path;
}
