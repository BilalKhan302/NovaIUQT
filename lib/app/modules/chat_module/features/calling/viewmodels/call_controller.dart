import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_socket_service.dart';
import '../apis/call_repository.dart';
import '../models/call_log.dart';
import '../models/call_models.dart';

enum CallPhase { idle, outgoing, incoming, active, ended }

class RemoteCallNotice {
  const RemoteCallNotice({required this.kind, required this.name});

  final String kind;
  final String name;
}

class CallState {
  const CallState({
    this.phase = CallPhase.idle,
    this.call,
    this.title = '',
    this.imageUrl = '',
    this.notice,
    this.micOn = true,
    this.cameraOn = false,
    this.speakerOn = false,
    this.busy = false,
    this.mediaRevision = 0,
    this.connectedAt,
    this.remoteMuted = const {},
    this.remoteCamera = const {},
    this.remoteNotice,
    this.minimized = false,
  });

  final CallPhase phase;
  final CallRecord? call;
  final String title;
  final String imageUrl;
  final String? notice;
  final bool micOn;
  final bool cameraOn;
  final bool speakerOn;
  final bool busy;
  final int mediaRevision;
  final DateTime? connectedAt;
  final Map<String, bool> remoteMuted;
  final Map<String, bool> remoteCamera;
  final RemoteCallNotice? remoteNotice;
  final bool minimized;

  bool get visible => phase != CallPhase.idle;

  CallState copyWith({
    CallPhase? phase,
    CallRecord? call,
    String? title,
    String? imageUrl,
    String? notice,
    bool clearNotice = false,
    bool? micOn,
    bool? cameraOn,
    bool? speakerOn,
    bool? busy,
    int? mediaRevision,
    DateTime? connectedAt,
    bool clearConnected = false,
    Map<String, bool>? remoteMuted,
    Map<String, bool>? remoteCamera,
    RemoteCallNotice? remoteNotice,
    bool clearRemoteNotice = false,
    bool? minimized,
  }) {
    return CallState(
      phase: phase ?? this.phase,
      call: call ?? this.call,
      title: title ?? this.title,
      imageUrl: imageUrl ?? this.imageUrl,
      notice: clearNotice ? null : notice ?? this.notice,
      micOn: micOn ?? this.micOn,
      cameraOn: cameraOn ?? this.cameraOn,
      speakerOn: speakerOn ?? this.speakerOn,
      busy: busy ?? this.busy,
      mediaRevision: mediaRevision ?? this.mediaRevision,
      connectedAt: clearConnected ? null : connectedAt ?? this.connectedAt,
      remoteMuted: remoteMuted ?? this.remoteMuted,
      remoteCamera: remoteCamera ?? this.remoteCamera,
      remoteNotice: clearRemoteNotice ? null : remoteNotice ?? this.remoteNotice,
      minimized: minimized ?? this.minimized,
    );
  }
}

final callControllerProvider = NotifierProvider<CallController, CallState>(
  CallController.new,
);

class CallController extends Notifier<CallState> {
  Room? room;
  StreamSubscription<ServerWsEvent>? _socketSub;
  StreamSubscription<void>? _killSub;
  EventsListener<RoomEvent>? _roomEvents;
  Timer? _endTimer;
  var _reconnects = 0;
  var _epoch = 0;
  String? _closedCallId;
  String? _logConversationId;
  Room? _connectingRoom;
  var _closedByMe = false;

  CallRepository get _repo => ref.read(callRepositoryProvider);

  String? get _me => ref.read(sessionProvider).value?.profile?.id;

  @override
  CallState build() {
    _bindSocket(ref.read(chatSocketControllerProvider));
    ref.listen(chatSocketControllerProvider, (previous, next) {
      _bindSocket(next);
    });
    ref.listen(sessionProvider, (previous, next) {
      final status = next.value?.status;
      final signedOut = next.value == null || status == SessionStatus.signedOut;
      if (signedOut && state.phase != CallPhase.idle) _dismissCall();
    });
    ref.onDispose(() {
      _socketSub?.cancel();
      _killSub?.cancel();
      _endTimer?.cancel();
      unawaited(_dropRoom());
    });
    Future.microtask(restore);
    return const CallState();
  }

  void _bindSocket(ChatSocketController socket) {
    _socketSub?.cancel();
    _killSub?.cancel();
    _socketSub = socket.events.listen(_onSocket);
    _killSub = socket.detached.listen((_) => endForAppKill());
  }

  Future<void> restore() async {
    if (state.phase == CallPhase.outgoing ||
        state.phase == CallPhase.incoming ||
        state.phase == CallPhase.active) {
      return;
    }
    try {
      final active = await _repo.active();
      if (!ref.mounted || active.call.id.isEmpty) return;
      final mine = active.call.participantFor(_me);
      if (mine?.isRinging == true && active.call.createdBy != _me) {
        state = state.copyWith(
          phase: CallPhase.incoming,
          call: active.call,
          title: _titleFor(active.call),
          imageUrl: _imageFor(active.call),
        );
        return;
      }
      if (mine?.isJoined == true && active.livekit != null) {
        final ticket = _epoch;
        final joined = await _connect(
          active.livekit!,
          camera: active.call.isVideo,
          speaker: active.call.isVideo,
          epoch: ticket,
        );
        if (!_open(ticket) || !joined) return;
        state = state.copyWith(
          phase: CallPhase.active,
          call: active.call,
          title: _titleFor(active.call),
          imageUrl: _imageFor(active.call),
          cameraOn: active.call.isVideo,
          speakerOn: active.call.isVideo,
          connectedAt: DateTime.now(),
        );
      }
    } catch (_) {}
  }

  Future<void> startPrivate({
    required String calleeId,
    required String mediaMode,
    required String title,
    String? imageUrl,
    String? conversationId,
  }) async {
    if (state.phase != CallPhase.idle && state.phase != CallPhase.ended) return;
    final ticket = _epoch;
    _closedCallId = null;
    _closedByMe = false;
    _logConversationId = conversationId;
    state = CallState(
      phase: CallPhase.outgoing,
      title: title,
      imageUrl: imageUrl ?? '',
      busy: true,
      speakerOn: mediaMode == 'video',
      cameraOn: mediaMode == 'video',
    );
    try {
      final result = await _repo.startPrivate(calleeId: calleeId, mediaMode: mediaMode);
      if (!_open(ticket)) {
        await _abandon(result.call, reason: 'cancelled');
        return;
      }
      if (result.livekit == null || result.call.endedReason == 'busy') {
        final busy = result.call.endedReason == 'busy';
        unawaited(
          publishCallLog(
            ref,
            call: result.call,
            reason: busy ? 'busy' : (result.call.endedReason ?? 'failed'),
            conversationHint: _logConversationId,
          ),
        );
        _finish(busy ? 'busy' : result.call.endedReason);
        return;
      }
      state = state.copyWith(call: result.call, busy: false);
      final joined = await _connect(
        result.livekit!,
        camera: mediaMode == 'video',
        speaker: mediaMode == 'video',
        epoch: ticket,
      );
      if (!_open(ticket) || !joined) return;
      state = state.copyWith(call: result.call, busy: false, clearNotice: true);
    } on AppFailure catch (failure) {
      if (!_open(ticket)) return;
      _finish(failure.serverMessage);
    }
  }

  Future<void> startGroup({
    required String conversationId,
    required String mediaMode,
    required String title,
    String? imageUrl,
    List<String> inviteeIds = const [],
  }) async {
    if (state.phase != CallPhase.idle && state.phase != CallPhase.ended) return;
    final ticket = _epoch;
    _closedCallId = null;
    _closedByMe = false;
    _logConversationId = conversationId;
    state = CallState(
      phase: CallPhase.outgoing,
      title: title,
      imageUrl: imageUrl ?? '',
      busy: true,
      speakerOn: true,
      cameraOn: mediaMode == 'video',
    );
    try {
      final result = await _repo.startGroup(
        conversationId: conversationId,
        mediaMode: mediaMode,
        inviteeIds: inviteeIds,
      );
      if (!_open(ticket)) {
        await _abandon(result.call, reason: 'cancelled');
        return;
      }
      if (result.livekit == null) {
        unawaited(
          publishCallLog(
            ref,
            call: result.call,
            reason: result.call.endedReason ?? 'failed',
            conversationHint: conversationId,
          ),
        );
        _finish(result.call.endedReason);
        return;
      }
      state = state.copyWith(call: result.call, busy: false);
      final joined = await _connect(
        result.livekit!,
        camera: mediaMode == 'video',
        speaker: true,
        epoch: ticket,
      );
      if (!_open(ticket) || !joined) return;
      state = state.copyWith(
        phase: CallPhase.active,
        call: result.call,
        busy: false,
        connectedAt: DateTime.now(),
      );
    } on AppFailure catch (failure) {
      if (!_open(ticket)) return;
      _finish(failure.serverMessage);
    }
  }

  Future<void> acceptIncoming() async {
    final call = state.call;
    if (call == null || state.phase != CallPhase.incoming) return;
    final ticket = _epoch;
    final join = call.isGroup || call.midCallInvite || call.isActive;
    final video = call.isVideo;
    final speaker = video || call.isGroup;
    state = state.copyWith(
      phase: CallPhase.active,
      busy: false,
      cameraOn: video,
      speakerOn: speaker,
      title: state.title.isEmpty ? _titleFor(call) : state.title,
    );
    try {
      final result = join ? await _repo.join(call.id) : await _repo.accept(call.id);
      if (!_open(ticket)) {
        await _abandon(result.call, reason: 'cancelled', leave: true);
        return;
      }
      state = state.copyWith(call: result.call, cameraOn: result.call.isVideo);
      if (result.livekit != null) {
        final joined = await _connect(
          result.livekit!,
          camera: result.call.isVideo,
          speaker: result.call.isVideo || call.isGroup,
          epoch: ticket,
        );
        if (!_open(ticket)) return;
        if (!joined) {
          _finish(null);
          return;
        }
      }
      if (!_open(ticket)) return;
      state = state.copyWith(
        phase: CallPhase.active,
        call: result.call,
        busy: false,
        cameraOn: result.call.isVideo,
        speakerOn: result.call.isVideo || call.isGroup,
        connectedAt: DateTime.now(),
        title: state.title.isEmpty ? _titleFor(result.call) : state.title,
      );
    } on AppFailure catch (failure) {
      if (!_open(ticket)) return;
      _finish(failure.serverMessage);
    }
  }

  Future<void> declineIncoming() async {
    final call = state.call;
    final id = call?.id;
    if (call != null) {
      unawaited(
        publishCallLog(
          ref,
          call: call,
          reason: 'declined',
          conversationHint: _logConversationId ?? call.conversationId,
        ),
      );
    }
    _closedByMe = true;
    _dismissCall();
    if (id != null && id.isNotEmpty) {
      unawaited(_endQuietly(() => _repo.decline(id)));
    }
  }

  void minimize() {
    if (!ref.mounted || !state.visible || state.minimized) return;
    state = state.copyWith(minimized: true);
  }

  void showCall() {
    if (!ref.mounted || !state.visible || !state.minimized) return;
    state = state.copyWith(minimized: false);
  }

  void hangUp() {
    final call = state.call;
    final reason = _localReason();
    final duration = _elapsed();
    final id = call?.id;
    final group = call?.isGroup == true;
    final joining = state.busy && state.phase == CallPhase.incoming;
    final cancel = call != null &&
        !joining &&
        (group
            ? call.joinedCount <= 1 && state.phase != CallPhase.active
            : state.phase == CallPhase.outgoing || call.isRinging);
    final hint = _logConversationId ?? call?.conversationId;
    _closedByMe = true;
    _dismissCall();
    if (call != null) {
      unawaited(
        publishCallLog(
          ref,
          call: call,
          reason: reason,
          durationSeconds: duration,
          conversationHint: hint,
        ),
      );
      if (id != null && id.isNotEmpty) {
        unawaited(_endCall(id, cancel: cancel, group: group));
      }
    }
  }

  void endForAppKill() {
    final call = state.call;
    final action = appKillCallAction(state);
    if (call == null || action == null) return;
    final id = call.id;
    _closedByMe = true;
    _dismissCall();
    unawaited(_endQuietly(() async {
      switch (action) {
        case 'decline':
          await _repo.decline(id);
        case 'cancel':
          await _repo.cancel(id);
        case 'leave':
          await _repo.leave(id);
        default:
          await _repo.end(id);
      }
    }));
  }

  Future<void> _endQuietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }

  Future<void> _endCall(
    String id, {
    required bool cancel,
    required bool group,
  }) async {
    try {
      if (cancel) {
        await _repo.cancel(id);
      } else if (group) {
        await _repo.leave(id);
      } else {
        await _repo.end(id);
      }
    } catch (_) {}
  }

  Future<void> setMuted(bool muted) async {
    final id = state.call?.id;
    state = state.copyWith(micOn: !muted);
    try {
      await room?.localParticipant?.setMicrophoneEnabled(!muted);
      if (id != null) await _repo.signal(id, muted: muted);
    } catch (_) {}
  }

  Future<void> setCamera(bool enabled) async {
    final call = state.call;
    if (call == null) return;
    try {
      if (enabled && !call.isVideo) {
        final refreshed = await _repo.mediaMode(call.id, 'video');
        if (refreshed.livekit != null) {
          await _connect(refreshed.livekit!, camera: true, speaker: true);
        }
        if (ref.mounted) {
          state = state.copyWith(call: refreshed.call, cameraOn: true, speakerOn: true);
        }
      }
      await room?.localParticipant?.setCameraEnabled(enabled);
      await _repo.signal(call.id, cameraOn: enabled);
      if (ref.mounted) state = state.copyWith(cameraOn: enabled, mediaRevision: state.mediaRevision + 1);
    } catch (_) {}
  }

  var _flippingCamera = false;
  var frontCamera = true;

  Future<void> flipCamera() async {
    if (_flippingCamera) return;
    final participant = room?.localParticipant;
    if (participant == null) return;
    LocalVideoTrack? camera;
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (track is LocalVideoTrack && publication.source == TrackSource.camera) {
        camera = track;
        break;
      }
    }
    if (camera == null) return;
    final options = camera.currentOptions;
    if (options is! CameraCaptureOptions) return;
    _flippingCamera = true;
    final nextFacing = options.cameraPosition.switched();
    try {
      final cameras = await Hardware.instance.videoInputs();
      final currentId = options.deviceId ?? Hardware.instance.selectedVideoInput?.deviceId;
      MediaDevice? next;
      for (final device in cameras) {
        if (device.deviceId.isEmpty || device.deviceId == currentId) continue;
        if (_cameraLabel(device.label, nextFacing)) {
          next = device;
          break;
        }
      }
      next ??= cameras.cast<MediaDevice?>().firstWhere(
        (device) =>
            device != null &&
            device.deviceId.isNotEmpty &&
            device.deviceId != currentId,
        orElse: () => null,
      );
      if (next == null) {
        await camera.setCameraPosition(nextFacing);
      } else {
        camera.currentOptions = options.copyWith(cameraPosition: nextFacing);
        await camera.switchCamera(next.deviceId, fastSwitch: true);
        Hardware.instance.selectedVideoInput = next;
      }
      _rememberFacing(nextFacing);
    } catch (_) {
      try {
        await camera.setCameraPosition(nextFacing);
        _rememberFacing(nextFacing);
      } catch (_) {}
    } finally {
      _flippingCamera = false;
    }
  }

  Future<void> setSpeaker(bool enabled) async {
    state = state.copyWith(speakerOn: enabled);
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(enabled);
    } catch (_) {}
  }

  void _rememberFacing(CameraPosition facing) {
    frontCamera = facing == CameraPosition.front;
    if (ref.mounted) {
      state = state.copyWith(mediaRevision: state.mediaRevision + 1);
    }
  }

  Future<void> invite(List<String> userIds) async {
    final id = state.call?.id;
    if (id == null || userIds.isEmpty) return;
    if (state.call?.isActive != true) await _refresh(id);
    if (!ref.mounted) return;
    if (state.call?.isActive != true) {
      throw const AppFailure(
        code: FailureCode.conflict,
        serverMessage: 'call_not_active',
      );
    }
    final updated = await _repo.addParticipants(id, userIds);
    if (!ref.mounted || updated.id.isEmpty) return;
    state = state.copyWith(call: updated);
  }

  Future<CallHistoryPage> history({String? filter, int offset = 0}) {
    return _repo.history(filter: filter, offset: offset);
  }

  void _onSocket(ServerWsEvent event) {
    if (event is ConnectionReadyEvent) {
      unawaited(restore());
      return;
    }
    if (event is! UnknownWsEvent || !event.type.startsWith('call.')) return;
    final data = event.data;
    final callId = jsonCallId(data);
    switch (event.type) {
      case 'call.incoming':
        if (state.phase == CallPhase.active || state.phase == CallPhase.outgoing) return;
        final incoming = CallRecord.fromIncoming(data);
        _closedByMe = false;
        _logConversationId = incoming.conversationId ?? _logConversationId;
        state = CallState(
          phase: CallPhase.incoming,
          call: incoming,
          title: incoming.participants.isEmpty ? '' : incoming.participants.first.label,
          imageUrl: callImageUrl(
            incoming.participants.isEmpty ? null : incoming.participants.first.profileImage,
          ),
        );
        unawaited(_refresh(incoming.id));
      case 'call.ringing':
        break;
      case 'call.accepted':
      case 'call.started':
        if (state.phase == CallPhase.outgoing || state.phase == CallPhase.active) {
          final nested = data['call'];
          final next = nested is Map
              ? CallRecord.fromJson(Map<String, dynamic>.from(nested))
              : null;
          state = state.copyWith(
            phase: CallPhase.active,
            call: next,
            connectedAt: state.connectedAt ?? DateTime.now(),
          );
          if (callId.isNotEmpty) unawaited(_refresh(callId));
        }
      case 'call.updated':
      case 'call.participant_joined':
      case 'call.participant_invited':
      case 'call.participant_declined':
      case 'call.participant_left':
        final nested = data['call'];
        if (nested is Map) {
          final next = CallRecord.fromJson(Map<String, dynamic>.from(nested));
          if (state.call == null || state.call!.id == next.id) {
            state = state.copyWith(call: next, title: state.title.isEmpty ? _titleFor(next) : state.title);
          }
        } else if (callId.isNotEmpty) {
          unawaited(_refresh(callId));
        }
      case 'call.mute_changed':
        final userId = data['user_id']?.toString();
        if (userId == null) return;
        state = state.copyWith(remoteMuted: {...state.remoteMuted, userId: data['muted'] == true});
      case 'call.camera_changed':
        final userId = data['user_id']?.toString();
        if (userId == null) return;
        state = state.copyWith(
          remoteCamera: {...state.remoteCamera, userId: data['camera_on'] == true},
        );
      case 'call.media_mode_changed':
        if (data['refresh_token'] == true && state.phase == CallPhase.active) {
          unawaited(_refreshToken());
        }
      case 'call.declined':
      case 'call.cancelled':
      case 'call.missed':
      case 'call.ended':
      case 'call.busy':
        if (!_ownsCall(callId)) return;
        final current = state.call;
        final reason = switch (event.type) {
          'call.declined' => 'declined',
          'call.cancelled' => 'cancelled',
          'call.missed' => 'missed',
          'call.busy' => 'busy',
          _ => current?.endedReason ?? 'completed',
        };
        if (current != null) {
          unawaited(
            publishCallLog(
              ref,
              call: current,
              reason: reason,
              durationSeconds: _elapsed() ?? current.durationSeconds,
              conversationHint: _logConversationId ?? current.conversationId,
            ),
          );
        }
        if (event.type == 'call.busy' && state.phase == CallPhase.outgoing) {
          _finish('busy');
          return;
        }
        final who = state.title.trim();
        final notice = _closedByMe
            ? null
            : RemoteCallNotice(
                kind: switch (event.type) {
                  'call.cancelled' => 'cancelled',
                  'call.declined' => 'declined',
                  _ => 'ended',
                },
                name: who,
              );
        _dismissCall(notice: notice);
    }
  }

  Future<void> _refresh(String callId) async {
    if (callId.isEmpty) return;
    try {
      final call = await _repo.get(callId);
      if (!ref.mounted || state.call?.id != call.id && state.call != null) return;
      if (state.phase == CallPhase.idle) return;
      state = state.copyWith(call: call);
    } catch (_) {}
  }

  Future<void> _refreshToken() async {
    final id = state.call?.id;
    if (id == null) return;
    final ticket = _epoch;
    try {
      final next = await _repo.token(id);
      if (!_open(ticket) || next.livekit == null) return;
      await _connect(
        next.livekit!,
        camera: state.cameraOn,
        speaker: state.speakerOn,
        epoch: ticket,
      );
    } catch (_) {}
  }

  Future<bool> _connect(
    LiveKitSession session, {
    required bool camera,
    required bool speaker,
    int? epoch,
  }) async {
    final ticket = epoch ?? _epoch;
    if (!_open(ticket)) return false;
    await _dropRoom();
    if (!_open(ticket)) return false;
    final next = Room(roomOptions: _callRoomOptions);
    _connectingRoom = next;
    _roomEvents = next.createListener()
      ..on<TrackSubscribedEvent>((_) => _bumpMedia())
      ..on<TrackUnsubscribedEvent>((_) => _bumpMedia())
      ..on<LocalTrackPublishedEvent>((_) => _bumpMedia())
      ..on<TrackMutedEvent>((_) => _bumpMedia())
      ..on<TrackUnmutedEvent>((_) => _bumpMedia())
      ..on<ParticipantConnectedEvent>((_) => _bumpMedia())
      ..on<ParticipantDisconnectedEvent>((_) => _bumpMedia())
      ..on<RoomDisconnectedEvent>((_) {
        if (state.phase == CallPhase.active && _reconnects < 1 && _open(ticket)) {
          _reconnects += 1;
          unawaited(_refreshToken());
        }
      });
    try {
      await next.connect(session.url, session.token);
      if (!_open(ticket)) {
        _releaseAfterFrame(next);
        return false;
      }
      await next.localParticipant?.setMicrophoneEnabled(state.micOn);
      if (!_open(ticket)) {
        _releaseAfterFrame(next);
        return false;
      }
      if (camera) await next.localParticipant?.setCameraEnabled(true);
      try {
        await AudioManager.instance.setSpeakerOutputPreferred(speaker);
      } catch (_) {}
      if (!_open(ticket)) {
        _releaseAfterFrame(next);
        return false;
      }
      room = next;
      if (_connectingRoom == next) _connectingRoom = null;
      _reconnects = 0;
      _bumpMedia();
      return true;
    } catch (_) {
      if (_connectingRoom == next) _connectingRoom = null;
      _releaseAfterFrame(next);
      return false;
    }
  }

  void _bumpMedia() {
    if (!ref.mounted || state.phase == CallPhase.idle) return;
    state = state.copyWith(mediaRevision: state.mediaRevision + 1);
  }

  Future<void> _dropRoom() async {
    _roomEvents?.dispose();
    _roomEvents = null;
    final current = room;
    room = null;
    if (_connectingRoom == current) _connectingRoom = null;
    await _disposeRoom(current);
  }

  Future<void> _disposeRoom(Room? current) async {
    if (current == null) return;
    try {
      await current.disconnect();
    } catch (_) {}
    try {
      await current.dispose();
    } catch (_) {}
  }

  void _releaseAfterFrame(Room? dropping) {
    if (dropping == null) return;
    if (room == dropping) room = null;
    if (_connectingRoom == dropping) _connectingRoom = null;
    final binding = SchedulerBinding.instance;
    binding.scheduleFrame();
    binding.addPostFrameCallback((_) {
      unawaited(_disposeRoom(dropping));
    });
  }

  void _finish(String? notice) {
    _epoch += 1;
    _endTimer?.cancel();
    if (!ref.mounted) return;
    state = state.copyWith(
      phase: CallPhase.ended,
      notice: notice,
      busy: false,
      clearConnected: true,
    );
    final dropping = room ?? _connectingRoom;
    room = null;
    _connectingRoom = null;
    _roomEvents?.dispose();
    _roomEvents = null;
    _releaseAfterFrame(dropping);
    _endTimer = Timer(const Duration(milliseconds: 1200), () {
      if (ref.mounted && state.phase == CallPhase.ended) _clear();
    });
  }

  bool _ownsCall(String callId) {
    final current = state.call;
    if (state.phase == CallPhase.idle || current == null) return false;
    if (_closedCallId != null && (_closedCallId == current.id || _closedCallId == callId)) {
      return false;
    }
    if (callId.isNotEmpty && current.id != callId) return false;
    return true;
  }

  bool _open(int ticket) => ref.mounted && ticket == _epoch;

  String _localReason() {
    if (state.phase == CallPhase.active || state.connectedAt != null) return 'completed';
    if (state.phase == CallPhase.outgoing) return 'cancelled';
    if (state.phase == CallPhase.incoming && !state.busy) return 'declined';
    return 'cancelled';
  }

  int? _elapsed() {
    final started = state.connectedAt;
    if (started == null) return state.call?.durationSeconds;
    final seconds = DateTime.now().difference(started).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  Future<void> _abandon(CallRecord call, {required String reason, bool leave = false}) async {
    unawaited(
      publishCallLog(
        ref,
        call: call,
        reason: call.endedReason == 'busy' ? 'busy' : reason,
        conversationHint: _logConversationId ?? call.conversationId,
      ),
    );
    if (call.id.isEmpty || call.endedReason == 'busy') return;
    await _endQuietly(() {
      if (call.isGroup) return _repo.leave(call.id);
      if (leave) return _repo.end(call.id);
      return _repo.cancel(call.id);
    });
  }

  void clearRemoteNotice() {
    if (state.remoteNotice == null) return;
    state = state.copyWith(clearRemoteNotice: true);
  }

  /// Drops the on-screen call when a push says this call is already over.
  void closeIfMatches(String callId) {
    if (callId.isEmpty || state.call?.id != callId) return;
    if (state.phase == CallPhase.idle) return;
    _dismissCall();
  }

  void _dismissCall({RemoteCallNotice? notice}) {
    _epoch += 1;
    _endTimer?.cancel();
    final id = state.call?.id;
    if (id != null && id.isNotEmpty) _closedCallId = id;
    if (ref.mounted && (state.phase != CallPhase.idle || notice != null)) {
      state = CallState(remoteNotice: notice);
    }
    final events = _roomEvents;
    _roomEvents = null;
    events?.dispose();
    final dropping = room ?? _connectingRoom;
    room = null;
    _connectingRoom = null;
    _releaseAfterFrame(dropping);
  }

  void _clear() => _dismissCall();

  String _titleFor(CallRecord call) {
    final me = _me;
    for (final person in call.participants) {
      if (person.userId != me) return person.label;
    }
    return state.title;
  }

  String _imageFor(CallRecord call) {
    final me = _me;
    for (final person in call.participants) {
      if (person.userId != me) return callImageUrl(person.profileImage);
    }
    return '';
  }
}

const _callRoomOptions = RoomOptions(
  adaptiveStream: true,
  dynacast: true,
  defaultCameraCaptureOptions: CameraCaptureOptions(
    maxFrameRate: 30.0,
    params: VideoParameters(
      dimensions: VideoDimensionsPresets.h540_169,
      encoding: VideoEncoding(maxBitrate: 700000, maxFramerate: 30),
    ),
  ),
  defaultVideoPublishOptions: VideoPublishOptions(
    simulcast: true,
    degradationPreference: DegradationPreference.maintainFramerate,
    videoEncoding: VideoEncoding(maxBitrate: 700000, maxFramerate: 30),
    videoSimulcastLayers: [
      VideoParameters(
        dimensions: VideoDimensionsPresets.h360_169,
        encoding: VideoEncoding(maxBitrate: 280000, maxFramerate: 30),
      ),
    ],
    backupVideoCodec: BackupVideoCodec(enabled: false, simulcast: false),
  ),
);

/// Action sent when the app is removed from recents during a call.
String? appKillCallAction(CallState state) {
  final call = state.call;
  if (call == null || call.id.isEmpty) return null;
  return switch (state.phase) {
    CallPhase.incoming => 'decline',
    CallPhase.outgoing => 'cancel',
    CallPhase.active => call.isGroup ? 'leave' : 'end',
    CallPhase.idle || CallPhase.ended => null,
  };
}

bool _cameraLabel(String label, CameraPosition facing) {
  final text = label.toLowerCase();
  if (facing == CameraPosition.front) {
    return text.contains('front') || text.contains('user') || text.contains('face');
  }
  return text.contains('back') ||
      text.contains('rear') ||
      text.contains('environment');
}

String jsonCallId(Map<String, dynamic> data) {
  final direct = data['call_id'];
  if (direct is String && direct.isNotEmpty) return direct;
  final nested = data['call'];
  if (nested is Map) {
    final id = nested['id'] ?? nested['call_id'];
    if (id is String && id.isNotEmpty) return id;
  }
  final top = data['id'];
  if (top is String && top.isNotEmpty && data.containsKey('status')) return top;
  return '';
}
