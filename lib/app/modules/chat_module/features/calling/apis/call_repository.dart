import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/network/network.dart';
import '../models/call_models.dart';
import 'call_api.dart';

final callRepositoryProvider = Provider<CallRepository>((ref) {
  return CallRepository(ref.watch(callApiProvider));
});

class CallRepository {
  CallRepository(this._api);

  final CallApi _api;

  Future<CallActionResponse> startPrivate({
    required String calleeId,
    required String mediaMode,
    String? clientRequestId,
  }) {
    return guardApi(
      () => _api.startPrivate(
        calleeId: calleeId,
        mediaMode: mediaMode,
        clientRequestId: clientRequestId,
      ),
    );
  }

  Future<CallActionResponse> startGroup({
    required String conversationId,
    required String mediaMode,
    List<String> inviteeIds = const [],
    String? clientRequestId,
  }) {
    return guardApi(
      () => _api.startGroup(
        conversationId: conversationId,
        mediaMode: mediaMode,
        inviteeIds: inviteeIds,
        clientRequestId: clientRequestId,
      ),
    );
  }

  Future<CallActionResponse> active() =>
      shareInFlight('calls-active', () => guardApi(_api.active));

  Future<CallRecord> get(String callId) => guardApi(() => _api.get(callId));

  Future<CallHistoryPage> history({String? filter, int limit = 20, int offset = 0}) {
    return shareInFlight(
      'calls-history:$filter:$limit:$offset',
      () => guardApi(() => _api.history(filter: filter, limit: limit, offset: offset)),
    );
  }

  Future<CallActionResponse> accept(String callId) => guardApi(() => _api.accept(callId));

  Future<CallActionResponse> join(String callId) => guardApi(() => _api.join(callId));

  Future<CallRecord> addParticipants(String callId, List<String> userIds) {
    return guardApi(() => _api.addParticipants(callId, userIds));
  }

  Future<CallRecord> decline(String callId) => guardApi(() => _api.decline(callId));

  Future<CallRecord> cancel(String callId) => guardApi(() => _api.cancel(callId));

  Future<CallRecord> leave(String callId) => guardApi(() => _api.leave(callId));

  Future<CallRecord> end(String callId) => guardApi(() => _api.end(callId));

  Future<CallActionResponse> token(String callId) => guardApi(() => _api.token(callId));

  Future<CallActionResponse> mediaMode(String callId, String mediaMode) {
    return guardApi(() => _api.mediaMode(callId, mediaMode));
  }

  Future<void> signal(String callId, {bool? muted, bool? cameraOn}) {
    return guardApi(() => _api.signal(callId, muted: muted, cameraOn: cameraOn));
  }
}
