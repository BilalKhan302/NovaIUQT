import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/constants/api_paths.dart';
import 'package:iuqt/app/core/network/network.dart';
import '../models/call_models.dart';

final callApiProvider = Provider<CallApi>((ref) => CallApi(ref.watch(dioProvider)));

class CallApi {
  CallApi(this._dio);

  final Dio _dio;

  Future<CallActionResponse> startPrivate({
    required String calleeId,
    required String mediaMode,
    String? clientRequestId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.calls,
      data: {
        'callee_id': calleeId,
        'media_mode': mediaMode,
        'client_request_id': ?clientRequestId,
      },
    );
    return CallActionResponse.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> startGroup({
    required String conversationId,
    required String mediaMode,
    List<String> inviteeIds = const [],
    String? clientRequestId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.callsGroup,
      data: {
        'conversation_id': conversationId,
        'media_mode': mediaMode,
        'invitee_ids': ?inviteeIds.isEmpty ? null : inviteeIds,
        'client_request_id': ?clientRequestId,
      },
    );
    return CallActionResponse.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> active() async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.callsActive);
    final data = response.data ?? {};
    if (data['call'] == null) {
      return CallActionResponse(call: CallRecord.fromJson(const {}), livekit: null);
    }
    return CallActionResponse.fromJson(data);
  }

  Future<CallRecord> get(String callId) async {
    final response = await _dio.get<Map<String, dynamic>>(ApiPaths.call(callId));
    return _record(response.data ?? {});
  }

  Future<CallHistoryPage> history({
    String? filter,
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiPaths.callsHistory,
      queryParameters: {
        if (filter != null && filter.isNotEmpty) 'filter': filter,
        'limit': limit,
        'offset': offset,
      },
    );
    return CallHistoryPage.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> accept(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callAccept(callId));
    return CallActionResponse.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> join(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callJoin(callId));
    return CallActionResponse.fromJson(response.data ?? {});
  }

  CallRecord _record(Map<String, dynamic> data) {
    final nested = data['call'];
    if (nested is Map) {
      return CallRecord.fromJson(Map<String, dynamic>.from(nested));
    }
    return CallRecord.fromJson(data);
  }

  Future<CallRecord> addParticipants(String callId, List<String> userIds) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.callParticipants(callId),
      data: {'user_ids': userIds},
    );
    return _record(response.data ?? {});
  }

  Future<CallRecord> decline(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callDecline(callId));
    return CallRecord.fromJson(response.data ?? {});
  }

  Future<CallRecord> cancel(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callCancel(callId));
    return CallRecord.fromJson(response.data ?? {});
  }

  Future<CallRecord> leave(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callLeave(callId));
    return CallRecord.fromJson(response.data ?? {});
  }

  Future<CallRecord> end(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callEnd(callId));
    return CallRecord.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> token(String callId) async {
    final response = await _dio.post<Map<String, dynamic>>(ApiPaths.callToken(callId));
    return CallActionResponse.fromJson(response.data ?? {});
  }

  Future<CallActionResponse> mediaMode(String callId, String mediaMode) async {
    final response = await _dio.post<Map<String, dynamic>>(
      ApiPaths.callMediaMode(callId),
      data: {'media_mode': mediaMode},
    );
    return CallActionResponse.fromJson(response.data ?? {});
  }

  Future<void> signal(String callId, {bool? muted, bool? cameraOn}) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.callSignal(callId),
      data: {
        'muted': ?muted,
        'camera_on': ?cameraOn,
      },
    );
  }
}
